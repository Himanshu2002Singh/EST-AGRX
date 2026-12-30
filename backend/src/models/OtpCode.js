const { DataTypes } = require('sequelize');
const { sequelize } = require('../config/db');

const OtpCode = sequelize.define(
  'OtpCode',
  {
    id: {
      type: DataTypes.BIGINT.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    dialCode: {
      type: DataTypes.STRING(12),
      allowNull: false,
      field: 'dial_code',
    },
    phoneNumber: {
      type: DataTypes.STRING(32),
      allowNull: false,
      field: 'phone_number',
    },
    otpHash: {
      type: DataTypes.STRING(255),
      allowNull: false,
      field: 'otp_hash',
    },
    expiresAt: {
      type: DataTypes.DATE,
      allowNull: false,
      field: 'expires_at',
    },
    isUsed: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: false,
      field: 'is_used',
    },
  },
  {
    tableName: 'otp_codes',
    timestamps: true,
    underscored: true,
    indexes: [
      {
        fields: ['dial_code', 'phone_number'],
        name: 'idx_otp_phone',
      },
    ],
  }
);

module.exports = OtpCode;
