const { Field } = require('../models');

const EARTH_RADIUS_METERS = 6378137;

function toRad(deg) {
  return (deg * Math.PI) / 180;
}

/**
 * Computes geodesic polygon area in square meters using spherical excess
 * (same formula used by Turf.js / Google Maps spherical geometry).
 */
function calculatePolygonAreaSqMeters(points) {
  if (!Array.isArray(points) || points.length < 3) return 0;

  let total = 0;
  const n = points.length;

  for (let i = 0; i < n; i++) {
    const p1 = points[i];
    const p2 = points[(i + 1) % n];
    total +=
      (toRad(p2.lng) - toRad(p1.lng)) *
      (2 + Math.sin(toRad(p1.lat)) + Math.sin(toRad(p2.lat)));
  }

  return Math.abs((total * EARTH_RADIUS_METERS * EARTH_RADIUS_METERS) / 2);
}

/**
 * POST /api/fields (Protected)
 * Creates or updates the logged-in farmer's mapped field boundary.
 */
async function saveField(req, res, next) {
  try {
    const { fieldName, points, bankPartner } = req.body || {};

    if (!Array.isArray(points) || points.length < 3) {
      return res.status(400).json({
        success: false,
        message: 'At least 3 GPS boundary points are required to calculate area.',
      });
    }

    const sanitizedPoints = points.map((p, index) => {
      const lat = Number(p.lat);
      const lng = Number(p.lng);
      const accuracy = p.accuracy !== undefined ? Number(p.accuracy) : null;
      if (
        !Number.isFinite(lat) ||
        !Number.isFinite(lng) ||
        lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180
      ) {
        throw Object.assign(
          new Error(`Invalid GPS coordinates at point ${index + 1}.`),
          { statusCode: 400 }
        );
      }
      return {
        label: String(p.label || `Point ${String.fromCharCode(65 + index)}`),
        lat: Number(lat.toFixed(6)),
        lng: Number(lng.toFixed(6)),
        accuracy: accuracy !== null && Number.isFinite(accuracy)
          ? Number(accuracy.toFixed(2))
          : null,
      };
    });

    const areaSqMeters = calculatePolygonAreaSqMeters(sanitizedPoints);
    const areaAcres = areaSqMeters / 4046.8564224;
    const areaHectares = areaSqMeters / 10000;

    const cleanName = String(fieldName || 'My Field').trim() || 'My Field';
    const cleanBank = bankPartner ? String(bankPartner).trim() : '';

    let field = await Field.findOne({ where: { userId: req.user.id } });
    if (!field) {
      field = await Field.create({
        userId: req.user.id,
        fieldName: cleanName,
        pointsJson: sanitizedPoints,
        areaSqMeters,
        areaAcres,
        areaHectares,
        bankPartner: cleanBank,
        isCompleted: true,
      });
    } else {
      field.fieldName = cleanName;
      field.pointsJson = sanitizedPoints;
      field.areaSqMeters = areaSqMeters;
      field.areaAcres = areaAcres;
      field.areaHectares = areaHectares;
      field.bankPartner = cleanBank;
      field.isCompleted = true;
      await field.save();
    }

    return res.status(200).json({
      success: true,
      message: 'Field mapping saved successfully.',
      field: field.toSafeJSON(),
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * GET /api/fields/me (Protected)
 * Returns the logged-in farmer's saved field mapping (if any).
 */
async function getMyField(req, res, next) {
  try {
    const field = await Field.findOne({
      where: { userId: req.user.id },
      order: [['updatedAt', 'DESC']],
    });

    return res.status(200).json({
      success: true,
      field: field ? field.toSafeJSON() : null,
    });
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  saveField,
  getMyField,
  calculatePolygonAreaSqMeters,
};
