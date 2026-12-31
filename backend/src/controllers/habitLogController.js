const HabitLog = require('../models/HabitLog');
const Habit = require('../models/Habit');

// POST /api/habit-logs/toggle  { habitId, date: "YYYY-MM-DD" }
const toggleHabitLog = async (req, res, next) => {
  try {
    const { habitId, date } = req.body;
    if (!habitId || !date) {
      return res.status(400).json({ message: 'habitId and date (YYYY-MM-DD) are required' });
    }

    const habit = await Habit.findOne({ _id: habitId, userId: req.user._id });
    if (!habit) return res.status(404).json({ message: 'Habit not found' });

    const existing = await HabitLog.findOne({ habitId, date, userId: req.user._id });
    if (existing) {
      existing.completed = !existing.completed;
      await existing.save();
      return res.json(existing);
    }

    const log = await HabitLog.create({
      userId: req.user._id,
      habitId,
      date,
      completed: true,
    });
    res.status(201).json(log);
  } catch (error) {
    next(error);
  }
};

// GET /api/habit-logs?habitId=...&from=YYYY-MM-DD&to=YYYY-MM-DD
const getHabitLogs = async (req, res, next) => {
  try {
    const { habitId, from, to } = req.query;
    const filter = { userId: req.user._id };

    if (habitId) filter.habitId = habitId;
    if (from || to) {
      filter.date = {};
      if (from) filter.date.$gte = from;
      if (to) filter.date.$lte = to;
    }

    const logs = await HabitLog.find(filter).sort({ date: -1 });
    res.json(logs);
  } catch (error) {
    next(error);
  }
};

module.exports = { toggleHabitLog, getHabitLogs };