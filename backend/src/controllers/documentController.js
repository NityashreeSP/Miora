const Document = require('../models/Document');

// GET /api/documents?folder=...&q=...
const getDocuments = async (req, res, next) => {
  try {
    const { folder, q } = req.query;
    const filter = { userId: req.user._id };

    if (folder) filter.folder = folder;
    if (q && q.trim()) {
      const regex = new RegExp(q.trim(), 'i');
      filter.$or = [{ name: regex }, { description: regex }, { category: regex }];
    }

    const docs = await Document.find(filter).sort({ createdAt: -1 });
    res.json(docs);
  } catch (error) {
    next(error);
  }
};

// POST /api/documents
const createDocument = async (req, res, next) => {
  try {
    const doc = await Document.create({ ...req.body, userId: req.user._id });
    res.status(201).json(doc);
  } catch (error) {
    next(error);
  }
};

// PUT /api/documents/:id
const updateDocument = async (req, res, next) => {
  try {
    const doc = await Document.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!doc) return res.status(404).json({ message: 'Document not found' });
    res.json(doc);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/documents/:id
const deleteDocument = async (req, res, next) => {
  try {
    const doc = await Document.findOneAndDelete({ _id: req.params.id, userId: req.user._id });
    if (!doc) return res.status(404).json({ message: 'Document not found' });
    res.json({ message: 'Document deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getDocuments, createDocument, updateDocument, deleteDocument };