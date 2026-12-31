const express = require('express');
const router = express.Router();
const {
  getCategories,
  createCategory,
  updateCategory,
  deleteCategory,
} = require('../controllers/rememberCategoryController');
const {
  getNotes,
  createNote,
  updateNote,
  deleteNote,
} = require('../controllers/rememberNoteController');
const { protect } = require('../middleware/authMiddleware');

router.use(protect);

router.route('/categories').get(getCategories).post(createCategory);
router.route('/categories/:id').put(updateCategory).delete(deleteCategory);

router.route('/notes').get(getNotes).post(createNote);
router.route('/notes/:id').put(updateNote).delete(deleteNote);

module.exports = router;