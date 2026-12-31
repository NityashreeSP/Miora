const Task = require('../models/Task');
const Habit = require('../models/Habit');
const HabitLog = require('../models/HabitLog');
const Expense = require('../models/Expense');
const Note = require('../models/Note');
const Memory = require('../models/Memory');
const Notification = require('../models/Notification');

// GET /api/dashboard
const getDashboard = async (req, res, next) => {
  try {
    const userId = req.user._id;
    const now = new Date();
    const todayStr = now.toISOString().split('T')[0];

    const startOfToday = new Date();
    startOfToday.setHours(0, 0, 0, 0);
    const endOfToday = new Date();
    endOfToday.setHours(23, 59, 59, 999);

    const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);
    const endOfMonth = new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59, 999);

    const [
      todayTasks,
      upcomingTasks,
      activeHabits,
      todayHabitLogs,
      monthExpenses,
      recentNotes,
      recentMemories,
      unreadNotifications,
    ] = await Promise.all([
      Task.find({ userId, dueDate: { $gte: startOfToday, $lte: endOfToday } }).sort({
        isCompleted: 1,
        dueDate: 1,
      }),
      Task.find({ userId, dueDate: { $gt: endOfToday }, isCompleted: false })
        .sort({ dueDate: 1 })
        .limit(5),
      Habit.find({ userId, isActive: true }),
      HabitLog.find({ userId, date: todayStr, completed: true }),
      Expense.find({ userId, date: { $gte: startOfMonth, $lte: endOfMonth } }),
      Note.find({ userId, isArchived: false }).sort({ isPinned: -1, updatedAt: -1 }).limit(3),
      Memory.find({ userId }).sort({ date: -1 }).limit(4),
      Notification.countDocuments({ userId, isRead: false }),
    ]);

    let monthlyIncome = 0;
    let monthlyExpense = 0;
    monthExpenses.forEach((e) => {
      if (e.type === 'income') monthlyIncome += e.amount;
      else monthlyExpense += e.amount;
    });

    res.json({
      user: {
        name: req.user.name,
        bio: req.user.bio,
        homeHeroPhoto: req.user.homeHeroPhoto,
        themeMode: req.user.themeMode,
      },
      date: todayStr,
      tasks: {
        today: todayTasks,
        todayCompletedCount: todayTasks.filter((t) => t.isCompleted).length,
        todayTotalCount: todayTasks.length,
        upcoming: upcomingTasks,
      },
      habits: {
        totalActive: activeHabits.length,
        completedToday: todayHabitLogs.length,
        completedHabitIds: todayHabitLogs.map((l) => l.habitId),
      },
      finance: {
        monthlyIncome,
        monthlyExpense,
        balance: monthlyIncome - monthlyExpense,
      },
      recentNotes,
      recentMemories,
      unreadNotifications,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = { getDashboard };