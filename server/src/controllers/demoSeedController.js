const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const Parcel = require('../models/Parcel');
const ReturnAudit = require('../models/ReturnAudit');
const DisputeCase = require('../models/DisputeCase');
const Evidence = require('../models/Evidence');
const { uploadDir } = require('../middleware/upload');
const { isDemoSeedEnabled } = require('../utils/devSeedGuard');

const DEMO_MARKER = 'DEMO SEED v1';
const demoStatuses = ['Draft', 'Submitted', 'Under Courier Review', 'Settled', 'Rejected'];
let seedInProgress = false;

const createDemoPdf = (index, parcelCode) => {
  const lines = [
    'DEMO ONLY - SYNTHETIC PLACEHOLDER',
    `Sample record ${String(index).padStart(2, '0')} for ${parcelCode}.`,
    'Not a real photo, label, receipt, parcel, or proof.',
    'Generated for ParcelProof development UI testing only.',
    'The SHA-256 hash identifies these synthetic bytes only.',
  ];
  const stream = [
    'BT',
    '/F1 18 Tf',
    '50 740 Td',
    ...lines.flatMap((line, lineIndex) => [
      lineIndex ? '0 -32 Td' : '',
      `(${line.replace(/[\\()]/g, '\\$&')}) Tj`,
    ]).filter(Boolean),
    'ET',
  ].join('\n');
  const objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    `<< /Length ${Buffer.byteLength(stream, 'ascii')} >>\nstream\n${stream}\nendstream`,
  ];

  let document = '%PDF-1.4\n';
  const offsets = [0];
  for (const [index, object] of objects.entries()) {
    offsets.push(Buffer.byteLength(document, 'ascii'));
    document += `${index + 1} 0 obj\n${object}\nendobj\n`;
  }
  const crossReferenceOffset = Buffer.byteLength(document, 'ascii');
  document += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  for (const offset of offsets.slice(1)) {
    document += `${String(offset).padStart(10, '0')} 00000 n \n`;
  }
  document += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${crossReferenceOffset}\n%%EOF\n`;
  return Buffer.from(document, 'ascii');
};

const conflict = (message) => Object.assign(new Error(message), { statusCode: 409 });

const ensureLoopback = (req) => {
  const remoteAddress = (req.socket.remoteAddress || '').replace(/^::ffff:/, '');
  return ['127.0.0.1', '::1'].includes(remoteAddress);
};

const seedDemoData = async (req, res, next) => {
  if (!isDemoSeedEnabled() || !ensureLoopback(req)) {
    return res.status(404).json({ success: false, message: 'Not found.' });
  }

  const allowedEmail = (process.env.PARCELPROOF_DEMO_SEED_EMAIL || 'seller@parcelproof.pk').toLowerCase();
  if (req.user.email.toLowerCase() !== allowedEmail) {
    return res.status(403).json({ success: false, message: 'Use the configured development demo seller account.' });
  }
  if (seedInProgress) {
    return res.status(409).json({ success: false, message: 'A demo seed is already running.' });
  }

  seedInProgress = true;
  const created = { parcels: 0, returns: 0, disputes: 0, evidence: 0 };
  const existing = { parcels: 0, returns: 0, disputes: 0, evidence: 0 };
  const sellerId = req.sellerId;
  const now = Date.now();
  const parcelSpecs = [
    { courierCompany: 'TCS', shipmentStatus: 'Booked', productName: 'DEMO SAMPLE - Ceramic Mug Set', declaredValue: 4800 },
    { courierCompany: 'Leopards', shipmentStatus: 'In Transit', productName: 'DEMO SAMPLE - Desk Lamp', declaredValue: 7200 },
    { courierCompany: 'M&P', shipmentStatus: 'Out for Delivery', productName: 'DEMO SAMPLE - Notebook Bundle', declaredValue: 2600 },
    { courierCompany: 'Pakistan Post', shipmentStatus: 'Delivered', productName: 'DEMO SAMPLE - Cotton Scarf', declaredValue: 3900 },
    { courierCompany: 'Other', shipmentStatus: 'Returned', productName: 'DEMO SAMPLE - Phone Stand', declaredValue: 1800 },
  ];
  const returnStatuses = ['Pending Inspection', 'Valid Return', 'Dispute Required', 'Pending Inspection', 'Valid Return'];

  try {
    if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir, { recursive: true });

    const parcels = [];
    for (const [index, spec] of parcelSpecs.entries()) {
      const number = String(index + 1).padStart(2, '0');
      const parcelCode = `DEMO-PCL-${number}`;
      const marker = `${DEMO_MARKER} parcel ${number}`;
      let parcel = await Parcel.findOne({ sellerId, parcelCode });
      if (parcel) {
        if (parcel.notes !== marker) throw conflict(`Parcel code ${parcelCode} already exists without the demo marker; no data was changed.`);
        existing.parcels += 1;
      } else {
        parcel = await Parcel.create({
          sellerId,
          parcelCode,
          orderId: `DEMO-ORDER-${number}`,
          productName: spec.productName,
          quantity: index + 1,
          declaredValue: spec.declaredValue,
          customerName: `DEMO CUSTOMER ${number}`,
          customerPhone: `+92 300 00000${String(index + 1).padStart(2, '0')}`,
          shippingAddress: `DEMO ADDRESS ${number} - NOT A REAL DELIVERY ADDRESS`,
          courierCompany: spec.courierCompany,
          trackingNumber: `DEMO-TRACK-${number}`,
          dispatchDate: new Date(now - index * 24 * 60 * 60 * 1000),
          shipmentStatus: spec.shipmentStatus,
          notes: marker,
          statusHistory: [{
            previousStatus: spec.shipmentStatus,
            newStatus: spec.shipmentStatus,
            note: `${marker}; synthetic status for UI testing only.`,
          }],
        });
        created.parcels += 1;
      }
      parcels.push(parcel);
    }

    const evidenceRecords = [];
    for (const [index, parcel] of parcels.entries()) {
      const number = String(index + 1).padStart(2, '0');
      const originalFilename = `DEMO-EVIDENCE-${number}.pdf`;
      const storageKey = `demo-seed-v1-evidence-${number}.pdf`;
      const content = createDemoPdf(index + 1, parcel.parcelCode);
      const sha256Hash = crypto.createHash('sha256').update(content).digest('hex');
      let evidence = await Evidence.findOne({ sellerId, originalFilename });

      if (evidence) {
        if (evidence.storageKey !== storageKey || evidence.sha256Hash !== sha256Hash) {
          throw conflict(`${originalFilename} already exists with different content; no data was changed.`);
        }
        const filePath = path.join(uploadDir, evidence.storageKey);
        if (!fs.existsSync(filePath)) throw conflict(`${originalFilename} is missing from secure storage; it was not replaced.`);
        const storedHash = crypto.createHash('sha256').update(fs.readFileSync(filePath)).digest('hex');
        if (storedHash !== sha256Hash) throw conflict(`${originalFilename} does not match the synthetic demo file; it was not replaced.`);
        existing.evidence += 1;
      } else {
        const keyOwner = await Evidence.findOne({ storageKey });
        if (keyOwner) throw conflict(`Demo storage key ${storageKey} is already in use; no data was changed.`);
        const filePath = path.join(uploadDir, storageKey);
        if (fs.existsSync(filePath)) {
          const storedHash = crypto.createHash('sha256').update(fs.readFileSync(filePath)).digest('hex');
          if (storedHash !== sha256Hash) throw conflict(`Demo storage path ${storageKey} has different content; it was not replaced.`);
        } else {
          fs.writeFileSync(filePath, content, { flag: 'wx' });
        }
        evidence = await Evidence.create({
          parcelId: parcel._id,
          sellerId,
          evidenceType: 'PDF Document',
          originalFilename,
          storageKey,
          mimeType: 'application/pdf',
          fileSize: content.length,
          sha256Hash,
        });
        created.evidence += 1;
      }
      if (String(evidence.parcelId) !== String(parcel._id)) {
        throw conflict(`${originalFilename} is linked to a different parcel; no records were changed.`);
      }
      evidenceRecords.push(evidence);
    }

    const returns = [];
    for (const [index, parcel] of parcels.entries()) {
      const number = String(index + 1).padStart(2, '0');
      const auditCode = `DEMO-RET-${number}`;
      const marker = `${DEMO_MARKER} return ${number} - synthetic return scenario; not a real customer return.`;
      let audit = await ReturnAudit.findOne({ sellerId, auditCode });
      if (audit) {
        if (audit.reason !== marker || String(audit.parcelId) !== String(parcel._id)) {
          throw conflict(`Return code ${auditCode} already exists without the matching demo marker; no data was changed.`);
        }
        existing.returns += 1;
      } else {
        audit = await ReturnAudit.create({
          sellerId,
          parcelId: parcel._id,
          auditCode,
          reason: marker,
          returnDate: new Date(now - index * 12 * 60 * 60 * 1000),
          condition: {
            outerBoxIntact: index % 2 === 0,
            securitySealIntact: index % 3 !== 0,
            accessoriesPresent: index !== 2,
            itemMatchesOriginal: index !== 4,
            notes: `${DEMO_MARKER}; synthetic inspection details only.`,
          },
          evidenceIds: [evidenceRecords[index]._id],
          status: returnStatuses[index],
        });
        created.returns += 1;
      }
      returns.push(audit);
    }

    for (const [index, parcel] of parcels.entries()) {
      const number = String(index + 1).padStart(2, '0');
      const caseCode = `DEMO-DSP-${number}`;
      const marker = `${DEMO_MARKER} dispute ${number} - synthetic claim scenario; not filed with any courier.`;
      let dispute = await DisputeCase.findOne({ sellerId, caseCode });
      if (dispute) {
        if (
          dispute.reason !== marker ||
          String(dispute.parcelId) !== String(parcel._id) ||
          String(dispute.returnAuditId) !== String(returns[index]._id)
        ) {
          throw conflict(`Dispute code ${caseCode} already exists without the matching demo marker; no data was changed.`);
        }
        existing.disputes += 1;
      } else {
        const finalStatus = demoStatuses[index];
        dispute = await DisputeCase.create({
          sellerId,
          parcelId: parcel._id,
          returnAuditId: returns[index]._id,
          caseCode,
          reason: marker,
          claimAmount: parcel.declaredValue,
          status: finalStatus,
          evidenceIds: [evidenceRecords[index]._id],
          timeline: demoStatuses.slice(0, index + 1).map((status) => ({
            status,
            note: `${DEMO_MARKER}; synthetic timeline step only.`,
            changedAt: new Date(now - (index + 1) * 60 * 60 * 1000),
          })),
        });
        created.disputes += 1;
      }
    }

    const total = Object.values(created).reduce((sum, count) => sum + count, 0)
      + Object.values(existing).reduce((sum, count) => sum + count, 0);
    res.status(200).json({
      success: true,
      message: 'Demo seed complete. All records and PDF files are synthetic placeholders, not real shipment evidence.',
      marker: DEMO_MARKER,
      created,
      existing,
      totalDemoRecords: total,
    });
  } catch (error) {
    if (error.statusCode) {
      return res.status(error.statusCode).json({ success: false, message: error.message });
    }
    next(error);
  } finally {
    seedInProgress = false;
  }
};

module.exports = { seedDemoData };
