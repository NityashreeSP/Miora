const RememberCategory = require('../models/RememberCategory');
const RememberNote = require('../models/RememberNote');

// GET /api/remember/categories
const getCategories = async (req, res, next) => {
  try {
    const categories = await RememberCategory.find({ userId: req.user._id }).sort({ createdAt: -1 });
    res.json(categories);
  } catch (error) {
    next(error);
  }
};

// POST /api/remember/categories
const createCategory = async (req, res, next) => {
  try {
    const category = await RememberCategory.create({ ...req.body, userId: req.user._id });
    res.status(201).json(category);
  } catch (error) {
    next(error);
  }
};

// PUT /api/remember/categories/:id
const updateCategory = async (req, res, next) => {
  try {
    const category = await RememberCategory.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!category) return res.status(404).json({ message: 'Category not found' });
    res.json(category);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/remember/categories/:id
const deleteCategory = async (req, res, next) => {
  try {
    const category = await RememberCategory.findOneAndDelete({
      _id: req.params.id,
      userId: req.user._id,
    });
    if (!category) return res.status(404).json({ message: 'Category not found' });
    await RememberNote.deleteMany({ categoryId: category._id, userId: req.user._id });
    res.json({ message: 'Category and its notes deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getCategories, createCategory, updateCategory, deleteCategory };