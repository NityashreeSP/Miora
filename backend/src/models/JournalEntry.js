const mongoose = require('mongoose');

const mediaItemSchema = new mongoose.Schema(
  {
    url: { type: String, required: true }, // storage reference or URL
    type: { type: String, enum: ['image', 'video'], default: 'image' },
    caption: { type: String, default: '', trim: true },
    thumbnailUrl: { type: String, default: '' },
    
  },
  { _id: true }
);

const journalEntrySchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    title: { type: String, required: [true, 'Title is required'], trim: true },
    content: { type: String, required: [true, 'Content is required'] },
    entryType: {
      type: String,
      enum: ['reflection', 'gratitude', 'experience', 'goal', 'special'],
      default: 'reflection',
    },
    mood: {
      type: String,
      enum: ['happy', 'calm', 'neutral', 'stressed', 'sad', 'excited', 'grateful'],
      default: 'neutral',
    },
    date: { type: Date, default: Date.now },
    photo: { type: String, default: '' }, // <-- move it here
    media: [mediaItemSchema], // photos & videos
    tags: [{ type: String, trim: true }],
  },
  { timestamps: true }
);

module.exports = mongoose.model('JournalEntry', journalEntrySchema);