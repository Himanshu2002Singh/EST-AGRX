const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const { OAuth2Client } = require('google-auth-library');
const { Op } = require('sequelize');
const { User, OtpCode } = require('../models');
const { signToken } = require('../utils/jwt');
const { sendOTP, validatePhone } = require('../services/sms.service');

const googleClient = new OAuth2Client();
const ALLOWED_ROLES = new Set(['farmer', 'merchant', 'other']);
const ALLOWED_FARMER_SCALES = new Set(['small', 'big']);
const ALLOWED_LAND_OWNERSHIP = new Set(['own', 'leased']);
const ALLOWED_FARMING_TYPES = new Set([
  'poultry',
  'horticulture',
  'beekeeping',
  'commodity',
  'other',
]);
const ALLOWED_MERCHANT_TYPES = new Set([
  'buyer',
  'seller',
  'service_provider',
  'technology_partner',
]);

function normalizeStringArray(input, allowedSet) {
  if (!Array.isArray(input)) return [];
  const unique = new Set();
  for (const item of input) {
    const clean = String(item || '').trim().toLowerCase();
    if (allowedSet.has(clean)) {
      unique.add(clean);
    }
  }
  return Array.from(unique);
}

function normalizeRole(role) {
  const value = String(role || 'farmer').trim().toLowerCase();
  return ALLOWED_ROLES.has(value) ? value : 'farmer';
}

/**
 * POST /api/auth/google
 * Body: { idToken: string, role?: 'farmer' | 'merchant' | 'other' }
 */
async function googleLogin(req, res, next) {
  try {
    const { idToken, role } = req.body || {};

    if (!idToken || typeof idToken !== 'string') {
      return res.status(400).json({
        success: false,
        message: 'Google idToken is required.',
      });
    }

    const googleClientId = process.env.GOOGLE_CLIENT_ID;
    if (!googleClientId) {
      return res.status(500).json({
        success: false,
        message: 'GOOGLE_CLIENT_ID is not configured on the server.',
      });
    }

    const ticket = await googleClient.verifyIdToken({
      idToken,
      audience: googleClientId,
    });
    const payload = ticket.getPayload();

    if (!payload || !payload.sub || !payload.email) {
      return res.status(401).json({
        success: false,
        message: 'Invalid Google account payload.',
      });
    }

    const email = payload.email.toLowerCase();
    let user = await User.findOne({
      where: {
        [Op.or]: [{ googleId: payload.sub }, { email }],
      },
    });

    if (!user) {
      user = await User.create({
        role: normalizeRole(role),
        authProvider: 'google',
        googleId: payload.sub,
        email,
        fullName: payload.name || '',
        avatarUrl: payload.picture || '',
        isOnboarded: false,
        lastLoginAt: new Date(),
      });
    } else {
      user.googleId = payload.sub;
      if (!user.avatarUrl && payload.picture) user.avatarUrl = payload.picture;
      if (!user.fullName && payload.name) user.fullName = payload.name;
      if (role) user.role = normalizeRole(role);
      user.lastLoginAt = new Date();
      await user.save();
    }

    const token = signToken(user.id);

    return res.status(200).json({
      success: true,
      token,
      isOnboarded: user.isOnboarded,
      user: user.toSafeJSON(),
    });
  } catch (error) {
    if (error.message && error.message.toLowerCase().includes('token')) {
      return res.status(401).json({
        success: false,
        message: 'Invalid or expired Google ID token.',
      });
    }
    return next(error);
  }
}

/**
 * POST /api/auth/send-otp
 * Body: { dialCode, phoneNumber }
 * - For test phone `1234567890`: stores fixed OTP `123456` without calling 2Factor.
 * - For real numbers: generates a 6-digit OTP, logs it, sends via 2Factor SMS API, and stores hash in MySQL.
 */
async function sendOtp(req, res, next) {
  try {
    const { dialCode, phoneNumber } = req.body || {};

    if (!dialCode || !phoneNumber) {
      return res.status(400).json({
        success: false,
        message: 'dialCode and phoneNumber are required.',
      });
    }

    const cleanDial = String(dialCode).trim();
    const cleanPhone = String(phoneNumber).replace(/\D/g, '').trim();
    const isTestPhone = cleanPhone === '1234567890';

    if (!isTestPhone && !validatePhone(cleanDial, cleanPhone)) {
      return res.status(400).json({
        success: false,
        message: 'Please enter a valid mobile number.',
      });
    }

    // Mark previous unused OTPs for this phone as used
    await OtpCode.update(
      { isUsed: true },
      {
        where: {
          dialCode: cleanDial,
          phoneNumber: cleanPhone,
          isUsed: false,
        },
      }
    );

    const otp = isTestPhone ? '123456' : String(crypto.randomInt(100000, 999999));
    const otpHash = await bcrypt.hash(otp, 8);
    const expiresMinutes = Number(process.env.OTP_EXPIRES_MINUTES) || 5;
    const expiresAt = new Date(Date.now() + expiresMinutes * 60 * 1000);
    const smsEnabled = String(process.env.SEND_SMS_OTP || '').trim().toLowerCase() === 'true';

    if (isTestPhone) {
      console.log(`[TEST OTP] ${cleanDial} ${cleanPhone} => ${otp} (2Factor skipped)`);
    } else if (!smsEnabled) {
      console.log(`[DEV OTP - SMS OFF] ${cleanDial} ${cleanPhone} => ${otp} (2Factor skipped)`);
    } else {
      console.log(`[OTP] ${cleanDial} ${cleanPhone} => ${otp}`);
      await sendOTP(cleanDial, cleanPhone, otp);
    }

    await OtpCode.create({
      dialCode: cleanDial,
      phoneNumber: cleanPhone,
      otpHash,
      expiresAt,
      isUsed: false,
    });

    return res.status(200).json({
      success: true,
      message: `OTP sent to ${cleanDial} ${cleanPhone}.`,
      expiresInSeconds: expiresMinutes * 60,
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * POST /api/auth/verify-otp
 * Body: { dialCode, phoneNumber, otp, role?, countryName?, countryIsoCode? }
 * Verifies the latest OTP, finds or creates the user, and returns JWT + `isOnboarded`.
 */
async function verifyOtp(req, res, next) {
  try {
    const {
      dialCode,
      phoneNumber,
      otp,
      role,
      countryName,
      countryIsoCode,
    } = req.body || {};

    if (!dialCode || !phoneNumber || !otp) {
      return res.status(400).json({
        success: false,
        message: 'dialCode, phoneNumber, and otp are required.',
      });
    }

    const cleanDial = String(dialCode).trim();
    const cleanPhone = String(phoneNumber).replace(/\s+/g, '').trim();
    const cleanOtp = String(otp).trim();

    if (!/^\d{6}$/.test(cleanOtp)) {
      return res.status(400).json({
        success: false,
        message: 'OTP must be a 6-digit number.',
      });
    }

    const record = await OtpCode.findOne({
      where: {
        dialCode: cleanDial,
        phoneNumber: cleanPhone,
        isUsed: false,
      },
      order: [['createdAt', 'DESC']],
    });

    if (!record || record.expiresAt < new Date()) {
      return res.status(400).json({
        success: false,
        message: 'OTP has expired or was not found. Please resend OTP.',
      });
    }

    const isMatch = await bcrypt.compare(cleanOtp, record.otpHash);
    if (!isMatch) {
      return res.status(401).json({
        success: false,
        message: 'Invalid OTP. Please check and try again.',
      });
    }

    record.isUsed = true;
    await record.save();

    let user = await User.findOne({
      where: {
        dialCode: cleanDial,
        phoneNumber: cleanPhone,
      },
    });

    if (!user) {
      user = await User.create({
        role: normalizeRole(role),
        authProvider: 'phone_otp',
        dialCode: cleanDial,
        phoneNumber: cleanPhone,
        countryName: countryName ? String(countryName).trim() : '',
        countryIsoCode: countryIsoCode
          ? String(countryIsoCode).trim().toUpperCase()
          : '',
        isOnboarded: false,
        lastLoginAt: new Date(),
      });
    } else {
      if (role) user.role = normalizeRole(role);
      if (countryName && !user.countryName) {
        user.countryName = String(countryName).trim();
      }
      if (countryIsoCode && !user.countryIsoCode) {
        user.countryIsoCode = String(countryIsoCode).trim().toUpperCase();
      }
      user.lastLoginAt = new Date();
      await user.save();
    }

    const token = signToken(user.id);

    return res.status(200).json({
      success: true,
      token,
      isOnboarded: user.isOnboarded,
      user: user.toSafeJSON(),
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * POST /api/auth/onboarding (Protected)
 * Body: { fullName, countryName, countryIsoCode, dialCode, phoneNumber, languageCode, languageName, password? }
 */
async function completeOnboarding(req, res, next) {
  try {
    const {
      fullName,
      countryName,
      countryIsoCode,
      dialCode,
      phoneNumber,
      languageCode,
      languageName,
      password,
    } = req.body || {};

    if (!fullName || !countryName || !countryIsoCode || !dialCode || !phoneNumber) {
      return res.status(400).json({
        success: false,
        message:
          'fullName, countryName, countryIsoCode, dialCode, and phoneNumber are required.',
      });
    }

    const cleanPhone = String(phoneNumber).replace(/\s+/g, '').trim();
    if (cleanPhone.length < 6) {
      return res.status(400).json({
        success: false,
        message: 'Please provide a valid phone number.',
      });
    }

    const user = req.user;
    user.fullName = String(fullName).trim();
    user.countryName = String(countryName).trim();
    user.countryIsoCode = String(countryIsoCode).trim().toUpperCase();
    user.dialCode = String(dialCode).trim();
    user.phoneNumber = cleanPhone;
    user.languageCode = languageCode ? String(languageCode).trim() : 'en';
    user.languageName = languageName ? String(languageName).trim() : 'English';

    if (password && String(password).length > 0) {
      if (String(password).length < 6) {
        return res.status(400).json({
          success: false,
          message: 'Password must be at least 6 characters long.',
        });
      }
      user.passwordHash = await bcrypt.hash(String(password), 10);
    }

    user.isOnboarded = true;
    await user.save();

    return res.status(200).json({
      success: true,
      message: 'Onboarding completed.',
      user: user.toSafeJSON(),
    });
  } catch (error) {
    if (error.name === 'SequelizeUniqueConstraintError') {
      return res.status(409).json({
        success: false,
        message: 'This phone number is already registered with another account.',
      });
    }
    return next(error);
  }
}

/**
 * PUT /api/auth/categories (Protected)
 * Body (Farmer): { farmerScale?, landOwnership?, farmingTypes?, farmingTypeOther? }
 * Body (Merchant): { merchantTypes?, businessName?, businessAddress? }
 * Optional during onboarding and editable anytime later from Profile.
 */
async function updateCategories(req, res, next) {
  try {
    const {
      farmerScale,
      landOwnership,
      farmingTypes,
      farmingTypeOther,
      merchantTypes,
      businessName,
      businessAddress,
    } = req.body || {};

    const user = req.user;
    let touched = false;

    if (farmerScale !== undefined) {
      if (farmerScale === null || farmerScale === '') {
        user.farmerScale = null;
      } else {
        const cleanScale = String(farmerScale).trim().toLowerCase();
        if (!ALLOWED_FARMER_SCALES.has(cleanScale)) {
          return res.status(400).json({
            success: false,
            message: 'farmerScale must be "small" or "big".',
          });
        }
        user.farmerScale = cleanScale;
        touched = true;
      }
    }

    if (landOwnership !== undefined) {
      if (landOwnership === null || landOwnership === '') {
        user.landOwnership = null;
      } else {
        const cleanOwnership = String(landOwnership).trim().toLowerCase();
        if (!ALLOWED_LAND_OWNERSHIP.has(cleanOwnership)) {
          return res.status(400).json({
            success: false,
            message: 'landOwnership must be "own" or "leased".',
          });
        }
        user.landOwnership = cleanOwnership;
        touched = true;
      }
    }

    if (farmingTypes !== undefined) {
      if (!Array.isArray(farmingTypes)) {
        return res.status(400).json({
          success: false,
          message: 'farmingTypes must be an array.',
        });
      }
      const cleaned = normalizeStringArray(farmingTypes, ALLOWED_FARMING_TYPES);
      user.farmingTypes = cleaned;
      if (cleaned.length > 0) touched = true;
      if (!cleaned.includes('other')) {
        user.farmingTypeOther = '';
      }
    }

    if (farmingTypeOther !== undefined) {
      user.farmingTypeOther = String(farmingTypeOther || '').trim().slice(0, 160);
      if (user.farmingTypeOther.length > 0) touched = true;
    }

    if (merchantTypes !== undefined) {
      if (!Array.isArray(merchantTypes)) {
        return res.status(400).json({
          success: false,
          message: 'merchantTypes must be an array.',
        });
      }
      const cleaned = normalizeStringArray(merchantTypes, ALLOWED_MERCHANT_TYPES);
      user.merchantTypes = cleaned;
      if (cleaned.length > 0) touched = true;
    }

    if (businessName !== undefined) {
      user.businessName = String(businessName || '').trim().slice(0, 160);
    }

    if (businessAddress !== undefined) {
      user.businessAddress = String(businessAddress || '').trim().slice(0, 255);
    }

    if (touched) {
      user.categoriesCompleted = true;
    }

    await user.save();

    return res.status(200).json({
      success: true,
      message: 'Category preferences saved.',
      user: user.toSafeJSON(),
    });
  } catch (error) {
    return next(error);
  }
}

/**
 * GET /api/auth/me (Protected)
 */
async function getMe(req, res) {
  return res.status(200).json({
    success: true,
    user: req.user.toSafeJSON(),
  });
}

module.exports = {
  googleLogin,
  sendOtp,
  verifyOtp,
  completeOnboarding,
  updateCategories,
  getMe,
};
