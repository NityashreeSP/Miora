const RememberNote = require('../models/RememberNote');

// GET /api/remember/notes?categoryId=...&q=keyword
const getNotes = async (req, res, next) => {
  try {
    const { categoryId, q } = req.query;
    const filter = { userId: req.user._id };

    if (categoryId) filter.categoryId = categoryId;
    if (q && q.trim()) {
      const regex = new RegExp(q.trim(), 'i');
      filter.$or = [{ title: regex }, { description: regex }, { tags: regex }];
    }

    const notes = await RememberNote.find(filter)
      .populate('categoryId', 'name color icon')
      .sort({ isPinned: -1, createdAt: -1 });
    res.json(notes);
  } catch (error) {
    next(error);
  }
};

// POST /api/remember/notes
const createNote = async (req, res, next) => {
  try {
    const note = await RememberNote.create({ ...req.body, userId: req.user._id });
    res.status(201).json(note);
  } catch (error) {
    next(error);
  }
};

// PUT /api/remember/notes/:id
const updateNote = async (req, res, next) => {
  try {
    const note = await RememberNote.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!note) return res.status(404).json({ message: 'Memory note not found' });
    res.json(note);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/remember/notes/:id
const deleteNote = async (req, res, next) => {
  try {
    const note = await RememberNote.findOneAndDelete({
      _id: req.params.id,
      userId: req.user._id,
    });
    if (!note) return res.status(404).json({ message: 'Memory note not found' });
    res.json({ message: 'Memory note deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getNotes, createNote, updateNote, deleteNote };