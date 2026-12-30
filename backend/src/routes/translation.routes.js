const express = require('express');
const { fetchTranslations } = require('../controllers/translation.controller');

const router = express.Router();

// GET /api/translations/:lang
router.get('/:lang', fetchTranslations);

module.exports = router;
