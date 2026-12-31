const MonthlyReport = require('../models/MonthlyReport');
const Task = require('../models/Task');
const Habit = require('../models/Habit');
const HabitLog = require('../models/HabitLog');
const Expense = require('../models/Expense');
const SavingsGoal = require('../models/SavingsGoal');
const JournalEntry = require('../models/JournalEntry');
const Memory = require('../models/Memory');

// GET /api/monthly-reports?month=12&year=2026
const getMonthlyReport = async (req, res, next) => {
  try {
    const userId = req.user._id;
    const now = new Date();
    const year = parseInt(req.query.year, 10) || now.getFullYear();
    const month = parseInt(req.query.month, 10) || now.getMonth() + 1;

    const start = new Date(year, month - 1, 1);
    const end = new Date(year, month, 0, 23, 59, 59, 999);
    const monthStr = String(month).padStart(2, '0');
    const datePrefix = `${year}-${monthStr}`;

    const [tasks, habitLogs, habits, expenses, savingsGoals, journalCount, memories] =
      await Promise.all([
        Task.find({ userId, createdAt: { $gte: start, $lte: end } }),
        HabitLog.find({ userId, date: { $regex: `^${datePrefix}` }, completed: true }),
        Habit.find({ userId }),
        Expense.find({ userId, date: { $gte: start, $lte: end } }),
        SavingsGoal.find({ userId }),
        JournalEntry.countDocuments({ userId, date: { $gte: start, $lte: end } }),
        Memory.find({ userId, date: { $gte: start, $lte: end } }).sort({ date: -1 }).limit(5),
      ]);

    const tasksCompleted = tasks.filter((t) => t.isCompleted).length;
    const tasksPending = tasks.length - tasksCompleted;

    // Most consistent habit
    const habitCounts = {};
    habitLogs.forEach((log) => {
      const id = log.habitId.toString();
      habitCounts[id] = (habitCounts[id] || 0) + 1;
    });
    let topHabitId = null;
    let topCount = 0;
    Object.entries(habitCounts).forEach(([id, count]) => {
      if (count > topCount) {
        topCount = count;
        topHabitId = id;
      }
    });
    const topHabit = habits.find((h) => h._id.toString() === topHabitId);

    // Finance summary
    let totalIncome = 0;
    let totalExpenses = 0;
    const expenseBreakdown = {};
    expenses.forEach((e) => {
      if (e.type === 'income') totalIncome += e.amount;
      else {
        totalExpenses += e.amount;
        expenseBreakdown[e.category] = (expenseBreakdown[e.category] || 0) + e.amount;
      }
    });

    const savingsTotal = savingsGoals.reduce((sum, g) => sum + (g.currentAmount || 0), 0);

    const reportData = {
      userId,
      month,
      year,
      tasksCompleted,
      tasksPending,
      habitsCompleted: habitLogs.length,
      mostConsistentHabit: topHabit ? topHabit.title : '',
      totalIncome,
      totalExpenses,
      expenseBreakdown,
      savingsTotal,
      journalEntriesCount: journalCount,
      memoriesCount: memories.length,
      highlights: memories.map((m) => m.title),
    };

    const report = await MonthlyReport.findOneAndUpdate(
      { userId, year, month },
      reportData,
      { returnDocument: 'after', upsert: true }
    );

    res.json(report);
  } catch (error) {
    next(error);
  }
};

// GET /api/monthly-reports/history
const getReportHistory = async (req, res, next) => {
  try {
    const reports = await MonthlyReport.find({ userId: req.user._id }).sort({
      year: -1,
      month: -1,
    });
    res.json(reports);
  } catch (error) {
    next(error);
  }
};

module.exports = { getMonthlyReport, getReportHistory };