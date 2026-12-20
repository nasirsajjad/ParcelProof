const mongoose = require('mongoose');

const timelineSchema = new mongoose.Schema(
  {
    status: {
      type: String,
      enum: ['Draft', 'Submitted', 'Under Courier Review', 'Settled', 'Rejected'],
      required: true,
    },
    note: { type: String, trim: true, default: '' },
    changedAt: { type: Date, default: Date.now },
  },
  { _id: true }
);

const disputeCaseSchema = new mongoose.Schema(
  {
    sellerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    parcelId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Parcel',
      required: true,
      index: true,
    },
    returnAuditId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'ReturnAudit',
      default: null,
    },
    caseCode: { type: String, required: true, trim: true },
    reason: { type: String, required: true, trim: true, maxlength: 1000 },
    claimAmount: { type: Number, required: true, min: 0 },
    status: {
      type: String,
      enum: ['Draft', 'Submitted', 'Under Courier Review', 'Settled', 'Rejected'],
      default: 'Draft',
    },
    evidenceIds: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Evidence' }],
    timeline: [timelineSchema],
  },
  { timestamps: true }
);

disputeCaseSchema.index({ sellerId: 1, createdAt: -1 });
disputeCaseSchema.index({ sellerId: 1, caseCode: 1 }, { unique: true });

module.exports = mongoose.model('DisputeCase', disputeCaseSchema);
