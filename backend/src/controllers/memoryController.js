const Memory = require('../models/Memory');

// GET /api/memories?collectionName=...&q=...
const getMemories = async (req, res, next) => {
  try {
    const { collectionName, q } = req.query;
    const filter = { userId: req.user._id };

    if (collectionName) filter.collectionName = collectionName;
    if (q && q.trim()) {
      const regex = new RegExp(q.trim(), 'i');
      filter.$or = [{ title: regex }, { description: regex }, { location: regex }];
    }

    const memories = await Memory.find(filter).sort({ date: -1, createdAt: -1 });
    res.json(memories);
  } catch (error) {
    next(error);
  }
};

// POST /api/memories
const createMemory = async (req, res, next) => {
  try {
    const memory = await Memory.create({ ...req.body, userId: req.user._id });
    res.status(201).json(memory);
  } catch (error) {
    next(error);
  }
};

// PUT /api/memories/:id
const updateMemory = async (req, res, next) => {
  try {
    const memory = await Memory.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!memory) return res.status(404).json({ message: 'Memory not found' });
    res.json(memory);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/memories/:id
const deleteMemory = async (req, res, next) => {
  try {
    const memory = await Memory.findOneAndDelete({ _id: req.params.id, userId: req.user._id });
    if (!memory) return res.status(404).json({ message: 'Memory not found' });
    res.json({ message: 'Memory deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getMemories, createMemory, updateMemory, deleteMemory };