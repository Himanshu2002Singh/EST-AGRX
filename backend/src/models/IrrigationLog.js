const { DataTypes } = require('sequelize');
const { sequelize } = require('../config/db');

const IrrigationLog = sequelize.define(
  'IrrigationLog',
  {
    id: {
      type: DataTypes.BIGINT.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    userId: {
      type: DataTypes.BIGINT.UNSIGNED,
      allowNull: false,
      field: 'user_id',
    },
    fieldId: {
      type: DataTypes.BIGINT.UNSIGNED,
      allowNull: true,
      field: 'field_id',
    },
    logDate: {
      type: DataTypes.DATEONLY,
      allowNull: false,
      field: 'log_date',
    },
    method: {
      type: DataTypes.ENUM('drip', 'sprinkler', 'furrow', 'flood', 'manual'),
      allowNull: false,
      defaultValue: 'drip',
    },
    durationMinutes: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
      defaultValue: 0,
      field: 'duration_minutes',
    },
    waterLitres: {
      type: DataTypes.DOUBLE,
      allowNull: false,
      defaultValue: 0,
      field: 'water_litres',
    },
    soilMoisturePct: {
      type: DataTypes.DOUBLE,
      allowNull: true,
      field: 'soil_moisture_pct',
    },
    pumpSource: {
      type: DataTypes.ENUM('solar', 'electric', 'diesel', 'canal', 'manual'),
      allowNull: false,
      defaultValue: 'electric',
      field: 'pump_source',
    },
    waterSavedLitres: {
      type: DataTypes.DOUBLE,
      allowNull: false,
      defaultValue: 0,
      field: 'water_saved_litres',
    },
    notes: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
    photoUrl: {
      type: DataTypes.TEXT('long'),
      allowNull: true,
      field: 'photo_url',
    },
    photoUrls: {
      type: DataTypes.JSON,
      allowNull: true,
      field: 'photo_urls',
    },
  },
  {
    tableName: 'irrigation_logs',
    timestamps: true,
    underscored: true,
    indexes: [
      { fields: ['user_id', 'log_date'], name: 'idx_irrigation_user_date' },
      { fields: ['field_id'], name: 'idx_irrigation_field' },
    ],
  }
);

IrrigationLog.prototype.toSafeJSON = function toSafeJSON() {
  return {
    id: this.id,
    userId: this.userId,
    fieldId: this.fieldId || null,
    logDate: this.logDate,
    method: this.method,
    durationMinutes: this.durationMinutes,
    waterLitres: Number(this.waterLitres || 0),
    soilMoisturePct:
      this.soilMoisturePct === null || this.soilMoisturePct === undefined
        ? null
        : Number(this.soilMoisturePct),
    pumpSource: this.pumpSource,
    waterSavedLitres: Number(this.waterSavedLitres || 0),
    notes: this.notes || '',
    photoUrl: this.photoUrl || null,
    photoUrls: Array.isArray(this.photoUrls)
      ? this.photoUrls
      : this.photoUrl
        ? [this.photoUrl]
        : [],
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports = IrrigationLog;
