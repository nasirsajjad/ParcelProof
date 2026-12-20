const Parcel = require('../models/Parcel');
const Evidence = require('../models/Evidence');
const ReturnAudit = require('../models/ReturnAudit');
const DisputeCase = require('../models/DisputeCase');

const getDateFilter = (query) => {
  const createdAt = {};
  if (query.from && !Number.isNaN(Date.parse(query.from))) createdAt.$gte = new Date(query.from);
  if (query.to && !Number.isNaN(Date.parse(query.to))) {
    const end = new Date(query.to);
    end.setHours(23, 59, 59, 999);
    createdAt.$lte = end;
  }
  return createdAt;
};

const getReport = async (req, res, next) => {
  try {
    const filter = { sellerId: req.sellerId };
    const createdAt = getDateFilter(req.query);
    if (Object.keys(createdAt).length) filter.createdAt = createdAt;
    if (req.query.courier && req.query.courier !== 'All') filter.courierCompany = req.query.courier;

    const parcels = await Parcel.find(filter)
      .select('shipmentStatus courierCompany declaredValue createdAt')
      .lean();
    const parcelIds = parcels.map((parcel) => parcel._id);
    const [evidenceCount, evidenceParcelIds, returns, disputes] = parcelIds.length
      ? await Promise.all([
          Evidence.countDocuments({ sellerId: req.sellerId, parcelId: { $in: parcelIds } }),
          Evidence.distinct('parcelId', { sellerId: req.sellerId, parcelId: { $in: parcelIds } }),
          ReturnAudit.countDocuments({ sellerId: req.sellerId, parcelId: { $in: parcelIds } }),
          DisputeCase.find({ sellerId: req.sellerId, parcelId: { $in: parcelIds } }).select('status claimAmount').lean(),
        ])
      : [0, [], 0, []];

    const byStatus = {};
    const byCourier = {};
    let declaredValue = 0;
    for (const parcel of parcels) {
      byStatus[parcel.shipmentStatus] = (byStatus[parcel.shipmentStatus] || 0) + 1;
      const carrier = byCourier[parcel.courierCompany] || { parcels: 0, delivered: 0, declaredValue: 0 };
      carrier.parcels += 1;
      if (parcel.shipmentStatus === 'Delivered') carrier.delivered += 1;
      carrier.declaredValue += parcel.declaredValue || 0;
      byCourier[parcel.courierCompany] = carrier;
      declaredValue += parcel.declaredValue || 0;
    }
    Object.keys(byCourier).forEach((courier) => {
      const item = byCourier[courier];
      item.deliveryRate = item.parcels ? Math.round((item.delivered / item.parcels) * 10000) / 100 : 0;
    });

    const delivered = byStatus.Delivered || 0;
    const disputeSettled = disputes.filter((item) => item.status === 'Settled').length;
    const evidenceCoverage = parcels.length
      ? Math.round((parcels.filter((parcel) => evidenceParcelIds.some((id) => String(id) === String(parcel._id))).length / parcels.length) * 10000) / 100
      : 0;
    res.json({
      success: true,
      report: {
        totalParcels: parcels.length,
        deliveredParcels: delivered,
        deliveryRate: parcels.length ? Math.round((delivered / parcels.length) * 10000) / 100 : 0,
        declaredValue,
        totalEvidence: evidenceCount,
        evidenceCoverage,
        returnAudits: returns,
        disputeCases: disputes.length,
        settledDisputes: disputeSettled,
        disputeSettlementRate: disputes.length ? Math.round((disputeSettled / disputes.length) * 10000) / 100 : 0,
        byStatus,
        byCourier,
      },
    });
  } catch (error) {
    next(error);
  }
};

const escapeCsv = (value) => {
  const text = String(value ?? '');
  const safeText = /^[\t\r\n ]*[=+\-@]/.test(text) ? `'${text}` : text;
  return `"${safeText.replace(/"/g, '""')}"`;
};

const exportParcelsCsv = async (req, res, next) => {
  try {
    const filter = { sellerId: req.sellerId };
    const createdAt = getDateFilter(req.query);
    if (Object.keys(createdAt).length) filter.createdAt = createdAt;
    if (req.query.courier && req.query.courier !== 'All') filter.courierCompany = req.query.courier;
    const parcels = await Parcel.find(filter).sort({ createdAt: -1 }).lean();
    const columns = ['Parcel Code', 'Order ID', 'Product', 'Quantity', 'Declared Value (PKR)', 'Customer', 'Phone', 'Courier', 'Tracking Number', 'Status', 'Dispatch Date'];
    const rows = parcels.map((parcel) => [
      parcel.parcelCode, parcel.orderId, parcel.productName, parcel.quantity, parcel.declaredValue,
      parcel.customerName, parcel.customerPhone, parcel.courierCompany, parcel.trackingNumber,
      parcel.shipmentStatus, parcel.dispatchDate?.toISOString?.() || '',
    ]);
    const csv = [columns, ...rows].map((row) => row.map(escapeCsv).join(',')).join('\r\n');
    res.setHeader('Content-Type', 'text/csv; charset=utf-8');
    res.setHeader('Content-Disposition', 'attachment; filename="parcelproof-parcels.csv"');
    res.status(200).send(`\uFEFF${csv}`);
  } catch (error) {
    next(error);
  }
};

module.exports = { getReport, exportParcelsCsv };
