const User = require('./User');
const OtpCode = require('./OtpCode');
const Translation = require('./Translation');
const Field = require('./Field');
const InputRecord = require('./InputRecord');
const IrrigationLog = require('./IrrigationLog');

User.hasMany(Field, { foreignKey: 'user_id', as: 'fields' });
Field.belongsTo(User, { foreignKey: 'user_id', as: 'owner' });

User.hasMany(InputRecord, { foreignKey: 'user_id', as: 'inputRecords' });
InputRecord.belongsTo(User, { foreignKey: 'user_id', as: 'owner' });

User.hasMany(IrrigationLog, { foreignKey: 'user_id', as: 'irrigationLogs' });
IrrigationLog.belongsTo(User, { foreignKey: 'user_id', as: 'owner' });

Field.hasMany(IrrigationLog, { foreignKey: 'field_id', as: 'irrigationLogs' });
IrrigationLog.belongsTo(Field, { foreignKey: 'field_id', as: 'field' });

module.exports = {
  User,
  OtpCode,
  Translation,
  Field,
  InputRecord,
  IrrigationLog,
};
