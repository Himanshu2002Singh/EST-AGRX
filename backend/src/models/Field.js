const { DataTypes } = require('sequelize');
const { sequelize } = require('../config/db');

const Field = sequelize.define(
  'Field',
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
    fieldName: {
      type: DataTypes.STRING(120),
      allowNull: false,
      defaultValue: 'My Field',
      field: 'field_name',
    },
    pointsJson: {
      type: DataTypes.JSON,
      allowNull: false,
      field: 'points_json',
    },
    areaSqMeters: {
      type: DataTypes.DOUBLE,
      allowNull: false,
      defaultValue: 0,
      field: 'area_sq_meters',
    },
    areaAcres: {
      type: DataTypes.DOUBLE,
      allowNull: false,
      defaultValue: 0,
      field: 'area_acres',
    },
    areaHectares: {
      type: DataTypes.DOUBLE,
      allowNull: false,
      defaultValue: 0,
      field: 'area_hectares',
    },
    bankPartner: {
      type: DataTypes.STRING(120),
      allowNull: true,
      defaultValue: '',
      field: 'bank_partner',
    },
    isCompleted: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true,
      field: 'is_completed',
    },
  },
  {
    tableName: 'fields',
    timestamps: true,
    underscored: true,
    indexes: [
      {
        fields: ['user_id'],
        name: 'idx_fields_user',
      },
    ],
  }
);

Field.prototype.toSafeJSON = function toSafeJSON() {
  return {
    id: this.id,
    userId: this.userId,
    fieldName: this.fieldName,
    points: this.pointsJson,
    areaSqMeters: Number(this.areaSqMeters.toFixed(2)),
    areaAcres: Number(this.areaAcres.toFixed(4)),
    areaHectares: Number(this.areaHectares.toFixed(4)),
    bankPartner: this.bankPartner,
    isCompleted: this.isCompleted,
    updatedAt: this.updatedAt,
    createdAt: this.createdAt,
  };
};

module.exports = Field;
