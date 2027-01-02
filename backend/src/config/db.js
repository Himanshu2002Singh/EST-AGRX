const { Sequelize } = require('sequelize');

const dbHost = process.env.DB_HOST || '127.0.0.1';
const isLocalHost =
  dbHost === '127.0.0.1' || dbHost === 'localhost' || dbHost === '::1';
const allowPublicKeyRetrieval =
  process.env.DB_ALLOW_PUBLIC_KEY_RETRIEVAL === 'true' ||
  (process.env.DB_ALLOW_PUBLIC_KEY_RETRIEVAL !== 'false' && isLocalHost);

const dialectOptions = {};
if (process.env.DB_SSL === 'true') {
  dialectOptions.ssl = { rejectUnauthorized: true };
} else if (allowPublicKeyRetrieval) {
  dialectOptions.allowPublicKeyRetrieval = true;
}

const sequelize = new Sequelize(
  process.env.DB_NAME || 'farmer_application',
  process.env.DB_USER || 'root',
  process.env.DB_PASSWORD || '',
  {
    host: dbHost,
    port: Number(process.env.DB_PORT) || 3306,
    dialect: 'mysql',
    dialectOptions,
    logging: process.env.NODE_ENV === 'development' ? false : false,
    pool: {
      max: 10,
      min: 0,
      acquire: 30000,
      idle: 10000,
    },
  }
);

async function connectDB() {
  await sequelize.authenticate();
  console.log(
    `MySQL connected: ${process.env.DB_HOST || '127.0.0.1'}:${process.env.DB_PORT || 3306}/${process.env.DB_NAME || 'farmer_application'}`
  );
  // Sync schema safely (adds new columns when models evolve)
  await sequelize.sync({ alter: true });
  console.log('Sequelize models synchronized.');
}

module.exports = { sequelize, connectDB };
