const mongoose = require('mongoose');

const returnAuditSchema = new mongoose.Schema(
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
    auditCode: {
      type: String,
      required: true,
      trim: true,
    },
    returnDate: {
      type: Date,
      default: Date.now,
    },
    reason: {
      type: String,
      required: true,
      trim: true,
      maxlength: 1000,
    },
    condition: {
      outerBoxIntact: { type: Boolean, default: false },
      securitySealIntact: { type: Boolean, default: false },
      accessoriesPresent: { type: Boolean, default: false },
      itemMatchesOriginal: { type: Boolean, default: false },
      notes: { type: String, trim: true, default: '', maxlength: 2000 },
    },
    evidenceIds: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Evidence' }],
    status: {
      type: String,
      enum: ['Pending Inspection', 'Valid Return', 'Dispute Required'],
      default: 'Pending Inspection',
    },
  },
  { timestamps: true }
);

returnAuditSchema.index({ sellerId: 1, createdAt: -1 });
returnAuditSchema.index({ sellerId: 1, auditCode: 1 }, { unique: true });

module.exports = mongoose.model('ReturnAudit', returnAuditSchema);
