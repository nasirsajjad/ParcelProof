const mongoose = require('mongoose');
const Parcel = require('../models/Parcel');
const Evidence = require('../models/Evidence');
const ReturnAudit = require('../models/ReturnAudit');

const makeCode = () => `RET-${Date.now().toString(36).toUpperCase()}-${Math.random().toString(36).slice(2, 6).toUpperCase()}`;

const getReturns = async (req, res, next) => {
  try {
    const filter = { sellerId: req.sellerId };
    if (req.query.status && req.query.status !== 'All') filter.status = req.query.status;
    if (req.query.parcelId) filter.parcelId = req.query.parcelId;
    const returns = await ReturnAudit.find(filter)
      .populate('parcelId', 'parcelCode orderId customerName courierCompany trackingNumber shipmentStatus')
      .populate('evidenceIds', 'originalFilename evidenceType mimeType sha256Hash')
      .sort({ createdAt: -1 })
      .lean();
    res.json({ success: true, count: returns.length, returns });
  } catch (error) {
    next(error);
  }
};

const getReturn = async (req, res, next) => {
  try {
    const audit = await ReturnAudit.findOne({ _id: req.params.id, sellerId: req.sellerId })
      .populate('parcelId', 'parcelCode orderId customerName courierCompany trackingNumber shipmentStatus')
      .populate('evidenceIds', 'originalFilename evidenceType mimeType sha256Hash');
    if (!audit) return res.status(404).json({ success: false, message: 'Return audit not found.' });
    res.json({ success: true, audit });
  } catch (error) {
    next(error);
  }
};

const createReturn = async (req, res, next) => {
  try {
    const { parcelId, reason, returnDate, condition = {}, evidenceIds = [] } = req.body;
    if (!mongoose.isValidObjectId(parcelId) || !reason?.trim()) {
      return res.status(400).json({ success: false, message: 'A valid parcel and return reason are required.' });
    }
    const parcel = await Parcel.findOne({ _id: parcelId, sellerId: req.sellerId }).select('_id');
    if (!parcel) return res.status(404).json({ success: false, message: 'Parcel not found.' });
    if (!Array.isArray(evidenceIds) || evidenceIds.some((id) => !mongoose.isValidObjectId(id))) {
      return res.status(400).json({ success: false, message: 'Evidence IDs must be valid record IDs.' });
    }
    const evidence = evidenceIds.length
      ? await Evidence.find({ _id: { $in: evidenceIds }, parcelId, sellerId: req.sellerId }).select('_id')
      : [];
    if (evidence.length !== new Set(evidenceIds.map(String)).size) {
      return res.status(400).json({ success: false, message: 'Every selected evidence file must belong to this parcel.' });
    }
    const audit = await ReturnAudit.create({
      sellerId: req.sellerId,
      parcelId,
      auditCode: makeCode(),
      reason: reason.trim(),
      returnDate: returnDate ? new Date(returnDate) : new Date(),
      condition: {
        outerBoxIntact: Boolean(condition.outerBoxIntact),
        securitySealIntact: Boolean(condition.securitySealIntact),
        accessoriesPresent: Boolean(condition.accessoriesPresent),
        itemMatchesOriginal: Boolean(condition.itemMatchesOriginal),
        notes: String(condition.notes || '').trim(),
      },
      evidenceIds: evidence.map((item) => item._id),
    });
    res.status(201).json({ success: true, message: 'Return audit created.', audit });
  } catch (error) {
    next(error);
  }
};

const updateReturn = async (req, res, next) => {
  try {
    const audit = await ReturnAudit.findOne({ _id: req.params.id, sellerId: req.sellerId });
    if (!audit) return res.status(404).json({ success: false, message: 'Return audit not found.' });
    const { reason, returnDate, condition, evidenceIds, status } = req.body;
    if (typeof reason !== 'undefined') {
      if (!reason.trim()) return res.status(400).json({ success: false, message: 'Return reason cannot be empty.' });
      audit.reason = reason.trim();
    }
    if (returnDate) audit.returnDate = new Date(returnDate);
    if (condition && typeof condition === 'object') {
      for (const key of ['outerBoxIntact', 'securitySealIntact', 'accessoriesPresent', 'itemMatchesOriginal']) {
        if (typeof condition[key] === 'boolean') audit.condition[key] = condition[key];
      }
      if (typeof condition.notes === 'string') audit.condition.notes = condition.notes.trim();
    }
    if (typeof status !== 'undefined') {
      if (!['Pending Inspection', 'Valid Return', 'Dispute Required'].includes(status)) {
        return res.status(400).json({ success: false, message: 'Invalid return audit status.' });
      }
      audit.status = status;
    }
    if (typeof evidenceIds !== 'undefined') {
      if (!Array.isArray(evidenceIds) || evidenceIds.some((id) => !mongoose.isValidObjectId(id))) {
        return res.status(400).json({ success: false, message: 'Evidence IDs must be valid record IDs.' });
      }
      const evidence = evidenceIds.length
        ? await Evidence.find({ _id: { $in: evidenceIds }, parcelId: audit.parcelId, sellerId: req.sellerId }).select('_id')
        : [];
      if (evidence.length !== new Set(evidenceIds.map(String)).size) {
        return res.status(400).json({ success: false, message: 'Every selected evidence file must belong to this parcel.' });
      }
      audit.evidenceIds = evidence.map((item) => item._id);
    }
    await audit.save();
    res.json({ success: true, message: 'Return audit updated.', audit });
  } catch (error) {
    next(error);
  }
};

const deleteReturn = async (req, res, next) => {
  try {
    const audit = await ReturnAudit.findOneAndDelete({ _id: req.params.id, sellerId: req.sellerId });
    if (!audit) return res.status(404).json({ success: false, message: 'Return audit not found.' });
    res.json({ success: true, message: 'Return audit deleted.' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getReturns, getReturn, createReturn, updateReturn, deleteReturn };
