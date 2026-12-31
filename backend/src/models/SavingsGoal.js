const mongoose = require('mongoose');

const depositSchema = new mongoose.Schema(
  {
    amount: { type: Number, required: true, min: 0 },
    note: { type: String, default: '', trim: true },
    date: { type: Date, default: Date.now },
  },
  { _id: true }
);

const savingsGoalSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    title: { type: String, required: [true, 'Goal title is required'], trim: true },
    targetAmount: { type: Number, required: [true, 'Target amount is required'], min: 1 },
    currentAmount: { type: Number, default: 0, min: 0 },
    targetDate: { type: Date, default: null },
    category: { type: String, default: 'General', trim: true },
    deposits: [depositSchema],
  },
  { timestamps: true }
);

module.exports = mongoose.model('SavingsGoal', savingsGoalSchema);