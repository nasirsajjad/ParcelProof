const mongoose = require('mongoose');
const Parcel = require('../models/Parcel');
const Evidence = require('../models/Evidence');
const ReturnAudit = require('../models/ReturnAudit');
const DisputeCase = require('../models/DisputeCase');

const makeCode = () => `DSP-${Date.now().toString(36).toUpperCase()}-${Math.random().toString(36).slice(2, 6).toUpperCase()}`;
const statuses = ['Draft', 'Submitted', 'Under Courier Review', 'Settled', 'Rejected'];

const getDisputes = async (req, res, next) => {
  try {
    const filter = { sellerId: req.sellerId };
    if (req.query.status && req.query.status !== 'All') filter.status = req.query.status;
    const disputes = await DisputeCase.find(filter)
      .populate('parcelId', 'parcelCode orderId courierCompany trackingNumber shipmentStatus declaredValue')
      .populate('returnAuditId', 'auditCode status reason')
      .populate('evidenceIds', 'originalFilename evidenceType mimeType sha256Hash')
      .sort({ createdAt: -1 })
      .lean();
    res.json({ success: true, count: disputes.length, disputes });
  } catch (error) {
    next(error);
  }
};

const getDispute = async (req, res, next) => {
  try {
    const dispute = await DisputeCase.findOne({ _id: req.params.id, sellerId: req.sellerId })
      .populate('parcelId', 'parcelCode orderId courierCompany trackingNumber shipmentStatus declaredValue')
      .populate('returnAuditId', 'auditCode status reason')
      .populate('evidenceIds', 'originalFilename evidenceType mimeType sha256Hash');
    if (!dispute) return res.status(404).json({ success: false, message: 'Dispute case not found.' });
    res.json({ success: true, dispute });
  } catch (error) {
    next(error);
  }
};

const createDispute = async (req, res, next) => {
  try {
    const { parcelId, returnAuditId, reason, claimAmount, evidenceIds = [] } = req.body;
    const amount = Number(claimAmount);
    if (!mongoose.isValidObjectId(parcelId) || !reason?.trim() || !Number.isFinite(amount) || amount < 0) {
      return res.status(400).json({ success: false, message: 'A valid parcel, reason, and non-negative claim amount are required.' });
    }
    const parcel = await Parcel.findOne({ _id: parcelId, sellerId: req.sellerId }).select('_id');
    if (!parcel) return res.status(404).json({ success: false, message: 'Parcel not found.' });
    if (returnAuditId && !mongoose.isValidObjectId(returnAuditId)) {
      return res.status(400).json({ success: false, message: 'Return audit ID must be valid.' });
    }
    if (returnAuditId) {
      const audit = await ReturnAudit.findOne({ _id: returnAuditId, parcelId, sellerId: req.sellerId }).select('_id');
      if (!audit) return res.status(400).json({ success: false, message: 'Return audit must belong to this parcel and seller.' });
    }
    if (!Array.isArray(evidenceIds) || evidenceIds.some((id) => !mongoose.isValidObjectId(id))) {
      return res.status(400).json({ success: false, message: 'Evidence IDs must be valid record IDs.' });
    }
    const evidence = evidenceIds.length
      ? await Evidence.find({ _id: { $in: evidenceIds }, parcelId, sellerId: req.sellerId }).select('_id')
      : [];
    if (evidence.length !== new Set(evidenceIds.map(String)).size) {
      return res.status(400).json({ success: false, message: 'Every selected evidence file must belong to this parcel.' });
    }
    const dispute = await DisputeCase.create({
      sellerId: req.sellerId,
      parcelId,
      returnAuditId: returnAuditId || null,
      caseCode: makeCode(),
      reason: reason.trim(),
      claimAmount: amount,
      evidenceIds: evidence.map((item) => item._id),
      timeline: [{ status: 'Draft', note: 'Dispute dossier created.' }],
    });
    res.status(201).json({ success: true, message: 'Dispute dossier created.', dispute });
  } catch (error) {
    next(error);
  }
};

const updateDispute = async (req, res, next) => {
  try {
    const dispute = await DisputeCase.findOne({ _id: req.params.id, sellerId: req.sellerId });
    if (!dispute) return res.status(404).json({ success: false, message: 'Dispute case not found.' });
    const { reason, claimAmount, evidenceIds, status, note } = req.body;
    if (typeof reason !== 'undefined') {
      if (!reason.trim()) return res.status(400).json({ success: false, message: 'Dispute reason cannot be empty.' });
      dispute.reason = reason.trim();
    }
    if (typeof claimAmount !== 'undefined') {
      const amount = Number(claimAmount);
      if (!Number.isFinite(amount) || amount < 0) return res.status(400).json({ success: false, message: 'Claim amount must be non-negative.' });
      dispute.claimAmount = amount;
    }
    if (typeof evidenceIds !== 'undefined') {
      if (!Array.isArray(evidenceIds) || evidenceIds.some((id) => !mongoose.isValidObjectId(id))) {
        return res.status(400).json({ success: false, message: 'Evidence IDs must be valid record IDs.' });
      }
      const evidence = evidenceIds.length
        ? await Evidence.find({ _id: { $in: evidenceIds }, parcelId: dispute.parcelId, sellerId: req.sellerId }).select('_id')
        : [];
      if (evidence.length !== new Set(evidenceIds.map(String)).size) {
        return res.status(400).json({ success: false, message: 'Every selected evidence file must belong to this parcel.' });
      }
      dispute.evidenceIds = evidence.map((item) => item._id);
    }
    if (typeof status !== 'undefined') {
      if (!statuses.includes(status)) return res.status(400).json({ success: false, message: 'Invalid dispute status.' });
      if (dispute.status !== status) {
        dispute.status = status;
        dispute.timeline.push({ status, note: String(note || '').trim() || `Case status changed to ${status}.` });
      }
    }
    await dispute.save();
    res.json({ success: true, message: 'Dispute case updated.', dispute });
  } catch (error) {
    next(error);
  }
};

const deleteDispute = async (req, res, next) => {
  try {
    const dispute = await DisputeCase.findOneAndDelete({ _id: req.params.id, sellerId: req.sellerId });
    if (!dispute) return res.status(404).json({ success: false, message: 'Dispute case not found.' });
    res.json({ success: true, message: 'Dispute case deleted.' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getDisputes, getDispute, createDispute, updateDispute, deleteDispute };
