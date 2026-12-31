const mongoose = require('mongoose');

const wellnessLogSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    dateKey: { type: String, required: true, index: true }, // YYYY-MM-DD
    waterMl: { type: Number, default: 0 },
    waterGoalMl: { type: Number, default: 2500 },
    sleepHours: { type: Number, default: 0 },
    workoutMinutes: { type: Number, default: 0 },
    mood: { type: String, default: '' },
    notes: { type: String, default: '' },
  },
  { timestamps: true }
);

wellnessLogSchema.index({ userId: 1, dateKey: 1 }, { unique: true });

module.exports = mongoose.model('WellnessLog', wellnessLogSchema);