const JournalEntry = require('../models/JournalEntry');

// GET /api/journal?mood=...&q=...&from=YYYY-MM-DD&to=YYYY-MM-DD
const getEntries = async (req, res, next) => {
  try {
    const { mood, q, from, to } = req.query;
    const filter = { userId: req.user._id };

    if (mood) filter.mood = mood;
    if (from || to) {
      filter.date = {};
      if (from) filter.date.$gte = new Date(from);
      if (to) filter.date.$lte = new Date(`${to}T23:59:59.999Z`);
    }
    if (q && q.trim()) {
      const regex = new RegExp(q.trim(), 'i');
      filter.$or = [{ title: regex }, { content: regex }, { tags: regex }];
    }

    const entries = await JournalEntry.find(filter).sort({ date: -1, createdAt: -1 });
    res.json(entries);
  } catch (error) {
    next(error);
  }
};

// POST /api/journal
const createEntry = async (req, res, next) => {
  try {
    const entry = await JournalEntry.create({ ...req.body, userId: req.user._id });
    res.status(201).json(entry);
  } catch (error) {
    next(error);
  }
};

// PUT /api/journal/:id
const updateEntry = async (req, res, next) => {
  try {
    const entry = await JournalEntry.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!entry) return res.status(404).json({ message: 'Journal entry not found' });
    res.json(entry);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/journal/:id
const deleteEntry = async (req, res, next) => {
  try {
    const entry = await JournalEntry.findOneAndDelete({ _id: req.params.id, userId: req.user._id });
    if (!entry) return res.status(404).json({ message: 'Journal entry not found' });
    res.json({ message: 'Journal entry deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getEntries, createEntry, updateEntry, deleteEntry };