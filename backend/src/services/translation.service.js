const axios = require('axios');
const { Translation } = require('../models');

/**
 * Master English dictionary for the application UI.
 * Any missing keys for a requested language are translated ONCE via
 * Google Cloud Translation API and cached permanently in MySQL.
 */
const BASE_STRINGS = {
  // Brand & Common
  app_name: 'EST Agrx',
  app_tagline: 'Smart Farming • Supply Chain • Agri-Finance',
  cancel: 'Cancel',
  save: 'Save',
  skip: 'Skip',
  resend: 'Resend',
  or_divider: 'OR',
  coming_soon: 'Coming soon',

  // Login Screen
  login_title: 'Login',
  welcome_back: 'Welcome Back',
  login_subtitle: 'Select your role and sign in with Phone OTP or Google.',
  select_role: 'Select Role',
  role_farmer: 'Farmer',
  role_merchant: 'Merchant',
  role_other: 'Other',
  select_country: 'Select Country*',
  mobile_number: 'Mobile Number*',
  send_otp: 'Send OTP',
  enter_otp: 'Enter 6-digit OTP*',
  verify_login: 'Verify & Login',
  continue_google: 'Continue with Google',
  signing_in: 'Signing in...',
  terms_note:
    'By continuing, you agree to our Terms of Service & Privacy Policy.',

  // Onboarding Screen
  onboarding_title: 'Farmer Onboarding',
  complete_registration: 'Complete Your Registration',
  preferred_language: 'Preferred Language',
  full_name: 'Full Name*',
  create_password: 'Create Password (Optional)',
  confirm_password: 'Confirm Password (Optional)',
  save_continue: 'Save & Continue',
  registration_saved: 'Registration saved successfully!',

  // Bottom Navigation
  nav_home: 'Home',
  nav_field: 'Field',
  nav_reports: 'Reports',
  nav_profile: 'Profile',

  // Home Screen
  home_title: 'Farm & Crop Monitoring',
  smart_agri_hub: 'Smart Agriculture Hub',
  field_mapping: 'Field Mapping',
  mod_inputs: 'Agriculture Input Utilisation',
  mod_irrigation: 'Smart Irrigation Monitoring',
  mod_growth: 'Plant Growth – Daily & Weekly Tracking',
  mod_health: 'Plant Health Monitoring',
  mod_readiness: 'Harvest Readiness Assessment',
  mod_harvest: 'Harvested Quantity & Grade Recording',
  supply_chain_finance: 'Supply Chain & Agri-Finance',
  supply_chain: 'Supply Chain',
  transport_storage: 'Transport & Storage',
  agri_lending: 'Agri-Lending',
  credit_loans: 'Credit & Loans',

  // Profile Screen
  profile_title: 'Profile',
  country_language: 'Country & Language',
  my_mapped_fields: 'My Mapped Fields',
  lending_status: 'Financial & Lending Status',
  sign_out: 'Sign Out',
};

function normalizeLang(code) {
  return String(code || 'en')
    .trim()
    .toLowerCase()
    .replace(/[^a-z-]/g, '');
}

/**
 * Calls Google Cloud Translation API v2 for a batch of texts.
 */
async function callGoogleTranslateBatch(texts, targetLang, apiKey) {
  const url = 'https://translation.googleapis.com/language/translate/v2';
  const response = await axios.post(
    url,
    {
      q: texts,
      source: 'en',
      target: targetLang,
      format: 'text',
    },
    {
      params: { key: apiKey },
      timeout: 15000,
    }
  );

  const list = response.data?.data?.translations || [];
  return list.map((item) => item.translatedText || '');
}

/**
 * Returns a complete map of UI strings in the requested language.
 * Uses MySQL cache first; translates only missing keys via Google Translate API.
 */
async function getTranslations(requestedLang) {
  const lang = normalizeLang(requestedLang);
  if (!lang || lang === 'en') {
    return { languageCode: 'en', cached: true, translations: { ...BASE_STRINGS } };
  }

  const rows = await Translation.findAll({
    where: { languageCode: lang },
  });

  const cachedMap = {};
  for (const row of rows) {
    cachedMap[row.translationKey] = row.translatedText;
  }

  const allKeys = Object.keys(BASE_STRINGS);
  const missingKeys = allKeys.filter((k) => !cachedMap[k]);

  if (missingKeys.length === 0) {
    return { languageCode: lang, cached: true, translations: cachedMap };
  }

  const apiKey = process.env.GOOGLE_TRANSLATE_API_KEY;
  if (!apiKey) {
    // Graceful fallback to English until GOOGLE_TRANSLATE_API_KEY is configured
    const fallback = { ...BASE_STRINGS, ...cachedMap };
    return {
      languageCode: lang,
      cached: false,
      warning: 'GOOGLE_TRANSLATE_API_KEY is not configured; returning English fallback for missing keys.',
      translations: fallback,
    };
  }

  const textsToTranslate = missingKeys.map((k) => BASE_STRINGS[k]);
  const translatedTexts = await callGoogleTranslateBatch(
    textsToTranslate,
    lang,
    apiKey
  );

  const rowsToInsert = [];
  for (let i = 0; i < missingKeys.length; i++) {
    const key = missingKeys[i];
    const value = translatedTexts[i] || BASE_STRINGS[key];
    cachedMap[key] = value;
    rowsToInsert.push({
      languageCode: lang,
      translationKey: key,
      translatedText: value,
    });
  }

  if (rowsToInsert.length > 0) {
    await Translation.bulkCreate(rowsToInsert, { ignoreDuplicates: true });
  }

  return { languageCode: lang, cached: false, translations: cachedMap };
}

module.exports = {
  BASE_STRINGS,
  getTranslations,
};
