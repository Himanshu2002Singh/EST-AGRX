const { User } = require('../models');
const { verifyToken } = require('../utils/jwt');

async function requireAuth(req, res, next) {
  try {
    const authHeader = req.headers.authorization || '';
    if (!authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        message: 'Authorization token missing or invalid.',
      });
    }

    const token = authHeader.slice(7).trim();
    const payload = verifyToken(token);
    const user = await User.findByPk(payload.sub);

    if (!user) {
      return res.status(401).json({
        success: false,
        message: 'Account not found for this token.',
      });
    }

    req.user = user;
    return next();
  } catch (error) {
    return res.status(401).json({
      success: false,
      message: 'Invalid or expired authentication token.',
    });
  }
}

module.exports = { requireAuth };
