const axios = require('axios');

function validatePhone(dialCode, phone) {
  const digits = String(phone || '').replace(/\D/g, '');
  const cleanDial = String(dialCode || '').trim();

  // For Indian (+91) numbers, enforce standard 10-digit mobile format
  if (cleanDial === '+91') {
    return /^[6-9]\d{9}$/.test(digits);
  }

  // Generic international validation (6 to 15 digits)
  return /^\d{6,15}$/.test(digits);
}

/**
 * Sends a 6-digit OTP via 2Factor SMS API.
 * Uses TWOFACTOR_API_KEY and optional TWOFACTOR_OTP_TEMPLATE (defaults to OTP1).
 */
async function sendOTP(dialCode, phone, otp) {
  const apiKey = (process.env.TWOFACTOR_API_KEY || '')
    .trim()
    .replace(/^['"]|['"]$/g, '');
  const template = (process.env.TWOFACTOR_OTP_TEMPLATE || 'OTP1')
    .trim()
    .replace(/^['"]|['"]$/g, '');

  if (!apiKey) {
    throw new Error('TWOFACTOR_API_KEY environment variable not set');
  }

  const digits = String(phone || '').replace(/\D/g, '');
  const cleanDial = String(dialCode || '').trim();

  if (!validatePhone(cleanDial, digits)) {
    throw new Error('Invalid phone number format');
  }

  // For +91 use 10-digit format; for other countries pass dial digits + number
  const destination =
    cleanDial === '+91' ? digits : `${cleanDial.replace(/\D/g, '')}${digits}`;

  const url = `https://2factor.in/API/V1/${encodeURIComponent(apiKey)}/SMS/${encodeURIComponent(destination)}/${encodeURIComponent(otp)}/${encodeURIComponent(template)}`;

  try {
    const response = await axios.get(url, { timeout: 10000 });
    return response.data;
  } catch (error) {
    let details = 'Failed to send OTP via SMS service';
    if (error.response) {
      console.error('2Factor API Error Status:', error.response.status);
      console.error('2Factor API Response Body:', error.response.data);
      if (error.response.data && error.response.data.Details) {
        details = `SMS error: ${error.response.data.Details}`;
      }
    } else {
      console.error('2Factor API Error Message:', error.message);
    }
    throw new Error(details);
  }
}

module.exports = { sendOTP, validatePhone };
