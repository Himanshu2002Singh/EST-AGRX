const express = require('express');
const {
  googleLogin,
  sendOtp,
  verifyOtp,
  completeOnboarding,
  updateCategories,
  getMe,
} = require('../controllers/auth.controller');
const { requireAuth } = require('../middlewares/auth.middleware');

const router = express.Router();

// POST /api/auth/google
router.post('/google', googleLogin);

// POST /api/auth/send-otp
router.post('/send-otp', sendOtp);

// POST /api/auth/verify-otp
router.post('/verify-otp', verifyOtp);

// POST /api/auth/onboarding (requires JWT)
router.post('/onboarding', requireAuth, completeOnboarding);

// PUT /api/auth/categories (requires JWT)
router.put('/categories', requireAuth, updateCategories);

// GET /api/auth/me (requires JWT)
router.get('/me', requireAuth, getMe);

module.exports = router;
