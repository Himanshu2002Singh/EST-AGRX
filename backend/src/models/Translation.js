const { DataTypes } = require('sequelize');
const { sequelize } = require('../config/db');

const Translation = sequelize.define(
  'Translation',
  {
    id: {
      type: DataTypes.BIGINT.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    languageCode: {
      type: DataTypes.STRING(16),
      allowNull: false,
      field: 'language_code',
    },
    translationKey: {
      type: DataTypes.STRING(120),
      allowNull: false,
      field: 'translation_key',
    },
    translatedText: {
      type: DataTypes.TEXT,
      allowNull: false,
      field: 'translated_text',
    },
  },
  {
    tableName: 'translations',
    timestamps: true,
    underscored: true,
    indexes: [
      {
        unique: true,
        fields: ['language_code', 'translation_key'],
        name: 'uq_lang_key',
      },
    ],
  }
);

module.exports = Translation;
