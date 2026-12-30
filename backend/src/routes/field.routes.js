const express = require('express');
const { saveField, getMyField } = require('../controllers/field.controller');
const { requireAuth } = require('../middlewares/auth.middleware');

const router = express.Router();

// GET /api/fields/me
router.get('/me', requireAuth, getMyField);

// POST /api/fields
router.post('/', requireAuth, saveField);

module.exports = router;
