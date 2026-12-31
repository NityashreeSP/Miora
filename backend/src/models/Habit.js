const mongoose = require('mongoose');

const habitSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    title: { type: String, required: [true, 'Habit title is required'], trim: true },
    description: { type: String, default: '', trim: true },
    frequency: { type: String, enum: ['daily', 'weekdays'], default: 'daily' },
    targetDays: { type: [Number], default: [0, 1, 2, 3, 4, 5, 6] }, // 0=Sun ... 6=Sat
    reminderTime: { type: String, default: '' }, // e.g. "07:30"
    color: { type: String, default: '#B7C9B4' }, // muted sage default
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Habit', habitSchema);