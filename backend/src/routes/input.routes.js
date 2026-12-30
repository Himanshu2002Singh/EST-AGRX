const express = require('express');
const {
  listInputs,
  createInput,
  updateInput,
  deleteInput,
  uploadInputPhoto,
  uploadInputPhotos,
} = require('../controllers/input.controller');
const { requireAuth } = require('../middlewares/auth.middleware');
const { uploadPhoto } = require('../middlewares/upload.middleware');

const router = express.Router();

// POST /api/inputs/upload (single photo)
router.post('/upload', requireAuth, uploadPhoto.single('photo'), uploadInputPhoto);

// POST /api/inputs/upload-multiple (up to 10 photos)
router.post(
  '/upload-multiple',
  requireAuth,
  uploadPhoto.array('photos', 10),
  uploadInputPhotos
);

// GET /api/inputs
router.get('/', requireAuth, listInputs);

// POST /api/inputs
router.post('/', requireAuth, createInput);

// PUT /api/inputs/:id
router.put('/:id', requireAuth, updateInput);

// DELETE /api/inputs/:id
router.delete('/:id', requireAuth, deleteInput);

module.exports = router;
