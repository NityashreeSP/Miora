const mongoose = require('mongoose');

const memoryMediaSchema = new mongoose.Schema(
  {
    url: { type: String, required: true }, // storage reference or URL
    type: { type: String, enum: ['image', 'video'], default: 'image' },
    caption: { type: String, default: '', trim: true },
    thumbnailUrl: { type: String, default: '' },
  },
  { _id: true }
);

const memorySchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    title: { type: String, required: [true, 'Memory title is required'], trim: true },
    description: { type: String, default: '', trim: true },
    date: { type: Date, default: Date.now },
    location: { type: String, default: '', trim: true },
    collectionName: { type: String, default: 'Everyday', trim: true }, // Trips, Birthdays, College, etc.
    media: [memoryMediaSchema], // multiple photos & videos
  },
  { timestamps: true }
);

module.exports = mongoose.model('Memory', memorySchema);