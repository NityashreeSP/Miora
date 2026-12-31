const mongoose = require('mongoose');

const routineSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    title: { type: String, required: [true, 'Routine title is required'], trim: true },
    type: { type: String, enum: ['morning', 'night', 'custom'], default: 'custom' },
    steps: [{ type: String, trim: true }],
    reminderTime: { type: String, default: '' }, // e.g. "07:00"
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Routine', routineSchema);