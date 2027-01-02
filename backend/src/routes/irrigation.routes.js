const express = require('express');
const {
  getWeather,
  geocodeLocation,
  uploadIrrigationPhotos,
  listLogs,
  createLog,
  updateLog,
  deleteLog,
} = require('../controllers/irrigation.controller');
const { requireAuth } = require('../middlewares/auth.middleware');
const { uploadPhoto } = require('../middlewares/upload.middleware');

const router = express.Router();

router.use(requireAuth);

// GET /api/irrigation/weather?lat=&lng=&label=
router.get('/weather', getWeather);

// GET /api/irrigation/geocode?q=
router.get('/geocode', geocodeLocation);

// POST /api/irrigation/upload-multiple (up to 10 photos)
router.post(
  '/upload-multiple',
  uploadPhoto.array('photos', 10),
  uploadIrrigationPhotos
);

// CRUD for daily irrigation usage logs
router.get('/logs', listLogs);
router.post('/logs', createLog);
router.put('/logs/:id', updateLog);
router.delete('/logs/:id', deleteLog);

module.exports = router;
