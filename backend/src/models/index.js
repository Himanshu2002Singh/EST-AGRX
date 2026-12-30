const User = require('./User');
const OtpCode = require('./OtpCode');
const Translation = require('./Translation');
const Field = require('./Field');
const InputRecord = require('./InputRecord');

User.hasMany(Field, { foreignKey: 'user_id', as: 'fields' });
Field.belongsTo(User, { foreignKey: 'user_id', as: 'owner' });

User.hasMany(InputRecord, { foreignKey: 'user_id', as: 'inputRecords' });
InputRecord.belongsTo(User, { foreignKey: 'user_id', as: 'owner' });

module.exports = {
  User,
  OtpCode,
  Translation,
  Field,
  InputRecord,
};
