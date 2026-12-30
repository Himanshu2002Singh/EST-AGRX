const { DataTypes } = require('sequelize');
const { sequelize } = require('../config/db');

const User = sequelize.define(
  'User',
  {
    id: {
      type: DataTypes.BIGINT.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    role: {
      type: DataTypes.ENUM('farmer', 'merchant', 'other'),
      allowNull: false,
      defaultValue: 'farmer',
    },
    authProvider: {
      type: DataTypes.ENUM('google', 'phone_otp'),
      allowNull: false,
      field: 'auth_provider',
    },
    googleId: {
      type: DataTypes.STRING(128),
      allowNull: true,
      unique: true,
      field: 'google_id',
    },
    email: {
      type: DataTypes.STRING(191),
      allowNull: true,
      unique: true,
    },
    fullName: {
      type: DataTypes.STRING(160),
      allowNull: false,
      defaultValue: '',
      field: 'full_name',
    },
    avatarUrl: {
      type: DataTypes.TEXT,
      allowNull: true,
      field: 'avatar_url',
    },
    // Multi-country & language fields (meeting requirement)
    countryName: {
      type: DataTypes.STRING(100),
      allowNull: false,
      defaultValue: '',
      field: 'country_name',
    },
    countryIsoCode: {
      type: DataTypes.STRING(8),
      allowNull: false,
      defaultValue: '',
      field: 'country_iso_code',
    },
    dialCode: {
      type: DataTypes.STRING(12),
      allowNull: false,
      defaultValue: '',
      field: 'dial_code',
    },
    phoneNumber: {
      type: DataTypes.STRING(32),
      allowNull: true,
      field: 'phone_number',
    },
    languageCode: {
      type: DataTypes.STRING(16),
      allowNull: false,
      defaultValue: 'en',
      field: 'language_code',
    },
    languageName: {
      type: DataTypes.STRING(64),
      allowNull: false,
      defaultValue: 'English',
      field: 'language_name',
    },
    passwordHash: {
      type: DataTypes.STRING(255),
      allowNull: true,
      field: 'password_hash',
    },
    isOnboarded: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: false,
      field: 'is_onboarded',
    },
    lastLoginAt: {
      type: DataTypes.DATE,
      allowNull: false,
      defaultValue: DataTypes.NOW,
      field: 'last_login_at',
    },
  },
  {
    tableName: 'users',
    timestamps: true,
    underscored: true,
    indexes: [
      {
        unique: true,
        fields: ['dial_code', 'phone_number'],
        name: 'uq_users_phone',
      },
    ],
  }
);

User.prototype.toSafeJSON = function toSafeJSON() {
  return {
    id: this.id,
    role: this.role,
    authProvider: this.authProvider,
    email: this.email,
    fullName: this.fullName,
    avatarUrl: this.avatarUrl,
    countryName: this.countryName,
    countryIsoCode: this.countryIsoCode,
    dialCode: this.dialCode,
    phoneNumber: this.phoneNumber,
    languageCode: this.languageCode,
    languageName: this.languageName,
    isOnboarded: this.isOnboarded,
    lastLoginAt: this.lastLoginAt,
    createdAt: this.createdAt,
  };
};

module.exports = User;
