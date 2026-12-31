const mongoose = require('mongoose');

const rememberNoteSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    categoryId: { type: mongoose.Schema.Types.ObjectId, ref: 'RememberCategory', default: null, index: true },
    title: { type: String, required: [true, 'Title is required'], trim: true },
    description: { type: String, default: '', trim: true },
    importantDate: { type: Date, default: null },
    reminderAt: { type: Date, default: null },
    repeatReminder: {
      type: String,
      enum: ['none', 'daily', 'weekly', 'monthly', 'yearly'],
      default: 'none',
    },
    tags: [{ type: String, trim: true }],
    attachments: [{ type: String }], // storage references / URLs
    isPinned: { type: Boolean, default: false },
  },
  { timestamps: true }
);

module.exports = mongoose.model('RememberNote', rememberNoteSchema);