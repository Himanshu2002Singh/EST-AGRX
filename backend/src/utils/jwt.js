const jwt = require('jsonwebtoken');

function signToken(farmerId) {
  const secret = process.env.JWT_SECRET;
  if (!secret) {
    throw new Error('JWT_SECRET is missing in environment variables.');
  }

  return jwt.sign({ sub: String(farmerId) }, secret, {
    expiresIn: process.env.JWT_EXPIRES_IN || '30d',
  });
}

function verifyToken(token) {
  const secret = process.env.JWT_SECRET;
  if (!secret) {
    throw new Error('JWT_SECRET is missing in environment variables.');
  }

  return jwt.verify(token, secret);
}

module.exports = {
  signToken,
  verifyToken,
};
