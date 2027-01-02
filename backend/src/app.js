const path = require('path');
const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const authRoutes = require('./routes/auth.routes');
const translationRoutes = require('./routes/translation.routes');
const fieldRoutes = require('./routes/field.routes');
const inputRoutes = require('./routes/input.routes');
const irrigationRoutes = require('./routes/irrigation.routes');
const { uploadsDir } = require('./middlewares/upload.middleware');
const {
  notFoundHandler,
  errorHandler,
} = require('./middlewares/error.middleware');

const app = express();

// Core middleware
app.use(cors());
app.use(express.json({ limit: '15mb' }));
if (process.env.NODE_ENV !== 'test') {
  app.use(morgan('dev'));
}

// Static uploaded images folder (ignored by git)
app.use('/uploads', express.static(uploadsDir || path.join(__dirname, '..', 'uploads')));

// Health check
app.get('/api/health', (req, res) => {
  res.status(200).json({
    success: true,
    message: 'Farmer Application API is running',
    timestamp: new Date().toISOString(),
  });
});

// Routes
app.use('/api/auth', authRoutes);
app.use('/api/translations', translationRoutes);
app.use('/api/fields', fieldRoutes);
app.use('/api/inputs', inputRoutes);
app.use('/api/irrigation', irrigationRoutes);

// Error handling
app.use(notFoundHandler);
app.use(errorHandler);

module.exports = app;
