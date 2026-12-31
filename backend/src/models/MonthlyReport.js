const mongoose = require('mongoose');

const monthlyReportSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    month: { type: Number, required: true, min: 1, max: 12 },
    year: { type: Number, required: true },
    tasksCompleted: { type: Number, default: 0 },
    tasksPending: { type: Number, default: 0 },
    habitsCompleted: { type: Number, default: 0 },
    mostConsistentHabit: { type: String, default: '' },
    totalIncome: { type: Number, default: 0 },
    totalExpenses: { type: Number, default: 0 },
    expenseBreakdown: { type: Map, of: Number, default: {} },
    savingsTotal: { type: Number, default: 0 },
    journalEntriesCount: { type: Number, default: 0 },
    memoriesCount: { type: Number, default: 0 },
    highlights: [{ type: String }],
  },
  { timestamps: true }
);

monthlyReportSchema.index({ userId: 1, year: 1, month: 1 }, { unique: true });

module.exports = mongoose.model('MonthlyReport', monthlyReportSchema);