const mongoose = require('mongoose');

const rememberCategorySchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    name: { type: String, required: [true, 'Category name is required'], trim: true },
    description: { type: String, default: '', trim: true },
    icon: { type: String, default: 'folder' },
    color: { type: String, default: '#F6D8C6' }, // soft peach default
  },
  { timestamps: true }
);

module.exports = mongoose.model('RememberCategory', rememberCategorySchema);