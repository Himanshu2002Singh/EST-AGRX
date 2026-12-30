const { getTranslations } = require('../services/translation.service');

/**
 * GET /api/translations/:lang
 * Returns cached UI translations from MySQL, translating missing keys ONCE
 * using Google Cloud Translation API when GOOGLE_TRANSLATE_API_KEY is set.
 */
async function fetchTranslations(req, res, next) {
  try {
    const lang = req.params.lang || 'en';
    const result = await getTranslations(lang);
    return res.status(200).json({
      success: true,
      ...result,
    });
  } catch (error) {
    return next(error);
  }
}

module.exports = { fetchTranslations };
