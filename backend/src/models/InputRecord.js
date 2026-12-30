const { DataTypes } = require('sequelize');
const { sequelize } = require('../config/db');

const InputRecord = sequelize.define(
  'InputRecord',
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
    category: {
      type: DataTypes.ENUM(
        'seed',
        'fertiliser',
        'pesticide',
        'bio_input',
        'procurement',
        'labour',
        'other'
      ),
      allowNull: false,
    },
    cropType: {
      type: DataTypes.STRING(64),
      allowNull: false,
      defaultValue: '',
      field: 'crop_type',
    },
    subType: {
      type: DataTypes.STRING(64),
      allowNull: false,
      defaultValue: '',
      field: 'sub_type',
    },
    title: {
      type: DataTypes.STRING(160),
      allowNull: false,
    },
    brandOrSupplier: {
      type: DataTypes.STRING(160),
      allowNull: false,
      defaultValue: '',
      field: 'brand_or_supplier',
    },
    batchNumber: {
      type: DataTypes.STRING(80),
      allowNull: false,
      defaultValue: '',
      field: 'batch_number',
    },
    invoiceNumber: {
      type: DataTypes.STRING(80),
      allowNull: false,
      defaultValue: '',
      field: 'invoice_number',
    },
    quantity: {
      type: DataTypes.DOUBLE,
      allowNull: false,
      defaultValue: 0,
    },
    unit: {
      type: DataTypes.STRING(24),
      allowNull: false,
      defaultValue: 'kg',
    },
    applicationMethod: {
      type: DataTypes.STRING(64),
      allowNull: false,
      defaultValue: '',
      field: 'application_method',
    },
    targetPest: {
      type: DataTypes.STRING(160),
      allowNull: false,
      defaultValue: '',
      field: 'target_pest',
    },
    cost: {
      type: DataTypes.DOUBLE,
      allowNull: false,
      defaultValue: 0,
    },
    currency: {
      type: DataTypes.STRING(8),
      allowNull: false,
      defaultValue: 'USD',
    },
    paymentMode: {
      type: DataTypes.STRING(32),
      allowNull: false,
      defaultValue: 'Cash',
      field: 'payment_mode',
    },
    linkedBillId: {
      type: DataTypes.BIGINT.UNSIGNED,
      allowNull: true,
      field: 'linked_bill_id',
    },
    applicationDate: {
      type: DataTypes.DATEONLY,
      allowNull: false,
      field: 'application_date',
    },
    safeHarvestDays: {
      type: DataTypes.INTEGER,
      allowNull: true,
      field: 'safe_harvest_days',
    },
    isOrganic: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: false,
      field: 'is_organic',
    },
    formType: {
      type: DataTypes.STRING(40),
      allowNull: false,
      defaultValue: '',
      field: 'form_type',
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
    status: {
      type: DataTypes.ENUM('logged', 'ordered', 'delivered'),
      allowNull: false,
      defaultValue: 'logged',
    },
    notes: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
  },
  {
    tableName: 'input_records',
    timestamps: true,
    underscored: true,
    indexes: [
      {
        fields: ['user_id', 'category'],
        name: 'idx_inputs_user_category',
      },
    ],
  }
);

InputRecord.prototype.toSafeJSON = function toSafeJSON() {
  return {
    id: this.id,
    userId: this.userId,
    fieldId: this.fieldId,
    category: this.category,
    cropType: this.cropType,
    subType: this.subType,
    title: this.title,
    brandOrSupplier: this.brandOrSupplier,
    batchNumber: this.batchNumber,
    invoiceNumber: this.invoiceNumber,
    quantity: Number(this.quantity),
    unit: this.unit,
    applicationMethod: this.applicationMethod,
    targetPest: this.targetPest,
    cost: Number(this.cost),
    currency: this.currency,
    paymentMode: this.paymentMode,
    linkedBillId: this.linkedBillId,
    applicationDate: this.applicationDate,
    safeHarvestDays: this.safeHarvestDays,
    isOrganic: this.isOrganic,
    formType: this.formType,
    photoUrl: this.photoUrl || null,
    photoUrls: Array.isArray(this.photoUrls)
      ? this.photoUrls
      : this.photoUrl
        ? [this.photoUrl]
        : [],
    status: this.status,
    notes: this.notes || '',
    createdAt: this.createdAt,
  };
};

module.exports = InputRecord;
