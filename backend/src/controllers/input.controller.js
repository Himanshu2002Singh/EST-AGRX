const { InputRecord, Field } = require('../models');

const VALID_CATEGORIES = new Set([
  'seed',
  'fertiliser',
  'pesticide',
  'bio_input',
  'procurement',
  'labour',
  'other',
]);

function buildSummary(records) {
  const counts = {
    seed: 0,
    fertiliser: 0,
    pesticide: 0,
    bio_input: 0,
    procurement: 0,
    labour: 0,
    other: 0,
  };
  const costByCategory = {
    seed: 0,
    fertiliser: 0,
    pesticide: 0,
    bio_input: 0,
    procurement: 0,
    labour: 0,
    other: 0,
  };
  let totalCost = 0;
  let totalBilledAmount = 0;

  for (const r of records) {
    const amount = Number(r.cost) || 0;
    if (counts[r.category] !== undefined) {
      counts[r.category] += 1;
      costByCategory[r.category] += amount;
    }
    // IMPORTANT: Procurement bills are traceability proofs (invoices), NOT
    // separate expenses — exclude them from `totalCost` to prevent double counting!
    if (r.category === 'procurement') {
      totalBilledAmount += amount;
    } else {
      totalCost += amount;
    }
  }

  return {
    totalRecords: records.length,
    totalCost: Number(totalCost.toFixed(2)),
    totalBilledAmount: Number(totalBilledAmount.toFixed(2)),
    counts,
    costByCategory,
  };
}

function normalizePhotoUrls(body) {
  if (Array.isArray(body.photoUrls)) {
    return body.photoUrls
      .map((u) => String(u || '').trim())
      .filter((u) => u.length > 0);
  }
  if (body.photoUrl && String(body.photoUrl).trim()) {
    return [String(body.photoUrl).trim()];
  }
  return [];
}

/**
 * GET /api/inputs?category=...
 */
async function listInputs(req, res, next) {
  try {
    const category = req.query.category
      ? String(req.query.category).trim().toLowerCase()
      : null;

    if (category && !VALID_CATEGORIES.has(category)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid category filter.',
      });
    }

    const allRecords = await InputRecord.findAll({
      where: { userId: req.user.id },
      order: [
        ['applicationDate', 'DESC'],
        ['createdAt', 'DESC'],
      ],
    });

    const filtered = category
      ? allRecords.filter((r) => r.category === category)
      : allRecords;

    return res.status(200).json({
      success: true,
      summary: buildSummary(allRecords),
      records: filtered.map((r) => r.toSafeJSON()),
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * POST /api/inputs (Protected)
 */
async function createInput(req, res, next) {
  try {
    const body = req.body || {};
    const cleanCategory = String(body.category || '').trim().toLowerCase();

    if (!VALID_CATEGORIES.has(cleanCategory)) {
      return res.status(400).json({
        success: false,
        message: 'Valid category is required.',
      });
    }

    if (!body.title || !String(body.title).trim()) {
      return res.status(400).json({
        success: false,
        message: 'Item title/name is required.',
      });
    }

    const field = await Field.findOne({ where: { userId: req.user.id } });
    const today = new Date().toISOString().slice(0, 10);

    const record = await InputRecord.create({
      userId: req.user.id,
      fieldId: field ? field.id : null,
      category: cleanCategory,
      cropType: String(body.cropType || '').trim(),
      subType: String(body.subType || '').trim(),
      title: String(body.title).trim(),
      brandOrSupplier: String(body.brandOrSupplier || '').trim(),
      batchNumber: String(body.batchNumber || '').trim(),
      invoiceNumber: String(body.invoiceNumber || '').trim(),
      quantity: Number(body.quantity) || 0,
      unit: String(body.unit || 'kg').trim(),
      applicationMethod: String(body.applicationMethod || '').trim(),
      targetPest: String(body.targetPest || '').trim(),
      cost: Number(body.cost) || 0,
      currency: String(body.currency || 'USD').trim().toUpperCase(),
      paymentMode: String(body.paymentMode || 'Cash').trim(),
      linkedBillId: body.linkedBillId ? Number(body.linkedBillId) : null,
      applicationDate: body.applicationDate
        ? String(body.applicationDate).trim()
        : today,
      safeHarvestDays:
        body.safeHarvestDays !== undefined &&
        body.safeHarvestDays !== null &&
        body.safeHarvestDays !== ''
          ? Number(body.safeHarvestDays)
          : null,
      isOrganic: Boolean(body.isOrganic),
      formType: String(body.formType || '').trim(),
      photoUrl: normalizePhotoUrls(body)[0] || null,
      photoUrls: normalizePhotoUrls(body),
      status:
        body.status && ['logged', 'ordered', 'delivered'].includes(body.status)
          ? body.status
          : cleanCategory === 'procurement'
            ? 'ordered'
            : 'logged',
      notes: body.notes ? String(body.notes).trim() : '',
    });

    return res.status(201).json({
      success: true,
      message: 'Input record saved.',
      record: record.toSafeJSON(),
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * PUT /api/inputs/:id (Protected)
 */
async function updateInput(req, res, next) {
  try {
    const id = req.params.id;
    const record = await InputRecord.findOne({
      where: { id, userId: req.user.id },
    });

    if (!record) {
      return res.status(404).json({
        success: false,
        message: 'Input record not found.',
      });
    }

    const body = req.body || {};
    if (body.cropType !== undefined) record.cropType = String(body.cropType).trim();
    if (body.subType !== undefined) record.subType = String(body.subType).trim();
    if (body.title !== undefined && String(body.title).trim()) {
      record.title = String(body.title).trim();
    }
    if (body.brandOrSupplier !== undefined) {
      record.brandOrSupplier = String(body.brandOrSupplier).trim();
    }
    if (body.batchNumber !== undefined) {
      record.batchNumber = String(body.batchNumber).trim();
    }
    if (body.invoiceNumber !== undefined) {
      record.invoiceNumber = String(body.invoiceNumber).trim();
    }
    if (body.quantity !== undefined) record.quantity = Number(body.quantity) || 0;
    if (body.unit !== undefined) record.unit = String(body.unit).trim();
    if (body.applicationMethod !== undefined) {
      record.applicationMethod = String(body.applicationMethod).trim();
    }
    if (body.targetPest !== undefined) {
      record.targetPest = String(body.targetPest).trim();
    }
    if (body.cost !== undefined) record.cost = Number(body.cost) || 0;
    if (body.currency !== undefined) {
      record.currency = String(body.currency).trim().toUpperCase();
    }
    if (body.paymentMode !== undefined) {
      record.paymentMode = String(body.paymentMode).trim();
    }
    if (body.linkedBillId !== undefined) {
      record.linkedBillId = body.linkedBillId ? Number(body.linkedBillId) : null;
    }
    if (body.applicationDate !== undefined) {
      record.applicationDate = String(body.applicationDate).trim();
    }
    if (body.safeHarvestDays !== undefined) {
      record.safeHarvestDays =
        body.safeHarvestDays === null || body.safeHarvestDays === ''
          ? null
          : Number(body.safeHarvestDays);
    }
    if (body.isOrganic !== undefined) record.isOrganic = Boolean(body.isOrganic);
    if (body.formType !== undefined) record.formType = String(body.formType).trim();
    if (body.photoUrls !== undefined || body.photoUrl !== undefined) {
      const normalized = normalizePhotoUrls(body);
      record.photoUrls = normalized;
      record.photoUrl = normalized[0] || null;
    }
    if (body.notes !== undefined) record.notes = String(body.notes).trim();
    if (
      body.status &&
      ['logged', 'ordered', 'delivered'].includes(body.status)
    ) {
      record.status = body.status;
    }

    await record.save();

    return res.status(200).json({
      success: true,
      message: 'Input record updated.',
      record: record.toSafeJSON(),
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * DELETE /api/inputs/:id (Protected)
 */
async function deleteInput(req, res, next) {
  try {
    const id = req.params.id;
    const deleted = await InputRecord.destroy({
      where: { id, userId: req.user.id },
    });

    if (!deleted) {
      return res.status(404).json({
        success: false,
        message: 'Input record not found.',
      });
    }

    return res.status(200).json({
      success: true,
      message: 'Input record deleted.',
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * POST /api/inputs/upload (Protected)
 * Accepts multipart image upload (field: "photo") saved under backend/uploads/.
 */
function uploadInputPhoto(req, res) {
  if (!req.file) {
    return res.status(400).json({
      success: false,
      message: 'No photo file uploaded.',
    });
  }

  return res.status(201).json({
    success: true,
    photoUrl: `/uploads/${req.file.filename}`,
  });
}

/**
 * POST /api/inputs/upload-multiple (Protected)
 * Accepts up to 10 images under field "photos" stored in backend/uploads/.
 */
function uploadInputPhotos(req, res) {
  const files = req.files || [];
  if (!Array.isArray(files) || files.length === 0) {
    return res.status(400).json({
      success: false,
      message: 'No photo files uploaded.',
    });
  }

  const photoUrls = files.map((f) => `/uploads/${f.filename}`);
  return res.status(201).json({
    success: true,
    photoUrls,
    photoUrl: photoUrls[0],
  });
}

module.exports = {
  listInputs,
  createInput,
  updateInput,
  deleteInput,
  uploadInputPhoto,
  uploadInputPhotos,
};
