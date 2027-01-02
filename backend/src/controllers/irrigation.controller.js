const { Field, IrrigationLog } = require('../models');
const {
  fetchWeatherForecast,
  searchLocations,
} = require('../services/weather.service');

const ALLOWED_METHODS = new Set(['drip', 'sprinkler', 'furrow', 'flood', 'manual']);
const ALLOWED_PUMP_SOURCES = new Set([
  'solar',
  'electric',
  'diesel',
  'canal',
  'manual',
]);

// Approximate efficiency saving ratio compared with traditional flood irrigation.
const METHOD_SAVING_FACTOR = {
  drip: 0.45,
  sprinkler: 0.30,
  furrow: 0.12,
  manual: 0.15,
  flood: 0.0,
};

function computeWaterSaved(method, waterLitres) {
  const factor = METHOD_SAVING_FACTOR[method] || 0;
  const litres = Number(waterLitres || 0);
  if (factor <= 0 || litres <= 0) return 0;
  // Compared to flood baseline = litres / (1 - factor)
  const floodEquivalent = litres / (1 - factor);
  return Number((floodEquivalent - litres).toFixed(1));
}

function fieldCentroid(points) {
  if (!Array.isArray(points) || points.length === 0) return null;
  let latSum = 0;
  let lngSum = 0;
  let count = 0;
  for (const pt of points) {
    const lat = Number(pt?.lat);
    const lng = Number(pt?.lng);
    if (Number.isFinite(lat) && Number.isFinite(lng)) {
      latSum += lat;
      lngSum += lng;
      count += 1;
    }
  }
  if (count === 0) return null;
  return { lat: latSum / count, lng: lngSum / count };
}

function buildSummary(logs) {
  let totalMinutes = 0;
  let totalLitres = 0;
  let totalSavedLitres = 0;
  let solarSessions = 0;

  for (const log of logs) {
    totalMinutes += Number(log.durationMinutes || 0);
    totalLitres += Number(log.waterLitres || 0);
    totalSavedLitres += Number(log.waterSavedLitres || 0);
    if (log.pumpSource === 'solar') solarSessions += 1;
  }

  // Indicative estimate: ~0.0005 kg CO2e saved per litre of pumped water avoided
  // (pump electricity/diesel + conveyance losses; clearly labeled as estimate in UI).
  const estimatedCo2SavedKg = Number((totalSavedLitres * 0.0005).toFixed(2));

  return {
    totalSessions: logs.length,
    totalMinutes,
    totalLitres: Number(totalLitres.toFixed(1)),
    totalSavedLitres: Number(totalSavedLitres.toFixed(1)),
    solarSessions,
    estimatedCo2SavedKg,
  };
}

/**
 * GET /api/irrigation/weather?lat=...&lng=...&label=...
 * Uses query lat/lng if provided, otherwise falls back to the farmer's mapped field centroid.
 */
async function getWeather(req, res, next) {
  try {
    const { lat, lng, label } = req.query || {};

    let targetLat = lat !== undefined && lat !== '' ? Number(lat) : null;
    let targetLng = lng !== undefined && lng !== '' ? Number(lng) : null;
    let targetLabel = label ? String(label).trim() : '';
    let locationSource = 'custom';

    if (targetLat === null || targetLng === null) {
      const field = await Field.findOne({
        where: { userId: req.user.id },
        order: [['updatedAt', 'DESC']],
      });
      const centroid = field ? fieldCentroid(field.pointsJson) : null;
      if (centroid) {
        targetLat = centroid.lat;
        targetLng = centroid.lng;
        targetLabel = field.fieldName || 'My Mapped Field';
        locationSource = 'mapped_field';
      } else {
        return res.status(200).json({
          success: true,
          hasLocation: false,
          message:
            'No mapped field coordinates found. Use phone GPS or search a city to view weather.',
          weather: null,
        });
      }
    }

    const weather = await fetchWeatherForecast({
      lat: targetLat,
      lng: targetLng,
      label: targetLabel,
    });

    return res.status(200).json({
      success: true,
      hasLocation: true,
      locationSource,
      weather,
    });
  } catch (error) {
    if (error.statusCode) {
      return res.status(error.statusCode).json({
        success: false,
        message: error.message,
      });
    }
    if (error.response || error.code === 'ECONNABORTED') {
      return res.status(502).json({
        success: false,
        message: 'Weather provider is temporarily unavailable. Please retry.',
      });
    }
    return next(error);
  }
}

/**
 * GET /api/irrigation/geocode?q=...
 */
async function geocodeLocation(req, res, next) {
  try {
    const q = String(req.query?.q || '').trim();
    if (q.length < 2) {
      return res.status(200).json({ success: true, results: [] });
    }
    const results = await searchLocations(q);
    return res.status(200).json({ success: true, results });
  } catch (error) {
    if (error.response || error.code === 'ECONNABORTED') {
      return res.status(502).json({
        success: false,
        message: 'Location search is temporarily unavailable.',
      });
    }
    return next(error);
  }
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
 * POST /api/irrigation/upload-multiple (Protected)
 * Accepts up to 10 image files under field `photos`.
 */
async function uploadIrrigationPhotos(req, res) {
  const files = Array.isArray(req.files) ? req.files : [];
  if (files.length === 0) {
    return res.status(400).json({
      success: false,
      message: 'Please attach at least one image file.',
    });
  }
  const photoUrls = files.map((f) => `/uploads/${f.filename}`);
  return res.status(200).json({
    success: true,
    photoUrl: photoUrls[0],
    photoUrls,
  });
}

/**
 * GET /api/irrigation/logs
 */
async function listLogs(req, res, next) {
  try {
    const logs = await IrrigationLog.findAll({
      where: { userId: req.user.id },
      order: [
        ['logDate', 'DESC'],
        ['id', 'DESC'],
      ],
    });

    return res.status(200).json({
      success: true,
      summary: buildSummary(logs),
      logs: logs.map((l) => l.toSafeJSON()),
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * POST /api/irrigation/logs
 */
async function createLog(req, res, next) {
  try {
    const {
      logDate,
      method,
      durationMinutes,
      waterLitres,
      soilMoisturePct,
      pumpSource,
      notes,
      fieldId,
    } = req.body || {};

    const cleanMethod = String(method || 'drip').trim().toLowerCase();
    if (!ALLOWED_METHODS.has(cleanMethod)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid irrigation method.',
      });
    }

    const cleanPump = String(pumpSource || 'electric').trim().toLowerCase();
    if (!ALLOWED_PUMP_SOURCES.has(cleanPump)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid pump source.',
      });
    }

    const duration = Math.max(0, Math.round(Number(durationMinutes || 0)));
    const litres = Math.max(0, Number(waterLitres || 0));
    if (duration <= 0 && litres <= 0) {
      return res.status(400).json({
        success: false,
        message: 'Please enter duration or water quantity.',
      });
    }

    let linkedFieldId = null;
    if (fieldId) {
      const ownedField = await Field.findOne({
        where: { id: fieldId, userId: req.user.id },
      });
      if (ownedField) linkedFieldId = ownedField.id;
    } else {
      const latestField = await Field.findOne({
        where: { userId: req.user.id },
        order: [['updatedAt', 'DESC']],
      });
      if (latestField) linkedFieldId = latestField.id;
    }

    const parsedDate =
      logDate && /^\d{4}-\d{2}-\d{2}$/.test(String(logDate).trim())
        ? String(logDate).trim()
        : new Date().toISOString().slice(0, 10);

    const parsedMoisture =
      soilMoisturePct === null || soilMoisturePct === undefined || soilMoisturePct === ''
        ? null
        : Math.min(100, Math.max(0, Number(soilMoisturePct)));
    const photoUrls = normalizePhotoUrls(req.body || {});

    const log = await IrrigationLog.create({
      userId: req.user.id,
      fieldId: linkedFieldId,
      logDate: parsedDate,
      method: cleanMethod,
      durationMinutes: duration,
      waterLitres: litres,
      soilMoisturePct: Number.isFinite(parsedMoisture) ? parsedMoisture : null,
      pumpSource: cleanPump,
      waterSavedLitres: computeWaterSaved(cleanMethod, litres),
      notes: notes ? String(notes).trim() : '',
      photoUrl: photoUrls.length > 0 ? photoUrls[0] : null,
      photoUrls,
    });

    return res.status(201).json({
      success: true,
      message: 'Irrigation log saved.',
      log: log.toSafeJSON(),
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * PUT /api/irrigation/logs/:id
 */
async function updateLog(req, res, next) {
  try {
    const log = await IrrigationLog.findOne({
      where: { id: req.params.id, userId: req.user.id },
    });
    if (!log) {
      return res.status(404).json({
        success: false,
        message: 'Irrigation log not found.',
      });
    }

    const {
      logDate,
      method,
      durationMinutes,
      waterLitres,
      soilMoisturePct,
      pumpSource,
      notes,
    } = req.body || {};

    if (method !== undefined) {
      const cleanMethod = String(method).trim().toLowerCase();
      if (!ALLOWED_METHODS.has(cleanMethod)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid irrigation method.',
        });
      }
      log.method = cleanMethod;
    }

    if (pumpSource !== undefined) {
      const cleanPump = String(pumpSource).trim().toLowerCase();
      if (!ALLOWED_PUMP_SOURCES.has(cleanPump)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid pump source.',
        });
      }
      log.pumpSource = cleanPump;
    }

    if (logDate && /^\d{4}-\d{2}-\d{2}$/.test(String(logDate).trim())) {
      log.logDate = String(logDate).trim();
    }
    if (durationMinutes !== undefined) {
      log.durationMinutes = Math.max(0, Math.round(Number(durationMinutes || 0)));
    }
    if (waterLitres !== undefined) {
      log.waterLitres = Math.max(0, Number(waterLitres || 0));
    }
    if (soilMoisturePct !== undefined) {
      if (soilMoisturePct === null || soilMoisturePct === '') {
        log.soilMoisturePct = null;
      } else {
        const m = Number(soilMoisturePct);
        log.soilMoisturePct = Number.isFinite(m) ? Math.min(100, Math.max(0, m)) : null;
      }
    }
    if (notes !== undefined) {
      log.notes = String(notes || '').trim();
    }
    if (req.body && (req.body.photoUrls !== undefined || req.body.photoUrl !== undefined)) {
      const photoUrls = normalizePhotoUrls(req.body);
      log.photoUrl = photoUrls.length > 0 ? photoUrls[0] : null;
      log.photoUrls = photoUrls;
    }

    log.waterSavedLitres = computeWaterSaved(log.method, log.waterLitres);
    await log.save();

    return res.status(200).json({
      success: true,
      message: 'Irrigation log updated.',
      log: log.toSafeJSON(),
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * DELETE /api/irrigation/logs/:id
 */
async function deleteLog(req, res, next) {
  try {
    const deleted = await IrrigationLog.destroy({
      where: { id: req.params.id, userId: req.user.id },
    });
    if (!deleted) {
      return res.status(404).json({
        success: false,
        message: 'Irrigation log not found.',
      });
    }
    return res.status(200).json({
      success: true,
      message: 'Irrigation log deleted.',
    });
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  getWeather,
  geocodeLocation,
  uploadIrrigationPhotos,
  listLogs,
  createLog,
  updateLog,
  deleteLog,
};
