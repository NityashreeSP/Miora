const Habit = require('../models/Habit');
const HabitLog = require('../models/HabitLog');

// GET /api/habits
const getHabits = async (req, res, next) => {
  try {
    const habits = await Habit.find({ userId: req.user._id, isActive: true }).sort({ createdAt: -1 });
    res.json(habits);
  } catch (error) {
    next(error);
  }
};

// POST /api/habits
const createHabit = async (req, res, next) => {
  try {
    const habit = await Habit.create({ ...req.body, userId: req.user._id });
    res.status(201).json(habit);
  } catch (error) {
    next(error);
  }
};

// PUT /api/habits/:id
const updateHabit = async (req, res, next) => {
  try {
    const habit = await Habit.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!habit) return res.status(404).json({ message: 'Habit not found' });
    res.json(habit);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/habits/:id
const deleteHabit = async (req, res, next) => {
  try {
    const habit = await Habit.findOneAndDelete({ _id: req.params.id, userId: req.user._id });
    if (!habit) return res.status(404).json({ message: 'Habit not found' });
    await HabitLog.deleteMany({ habitId: habit._id, userId: req.user._id });
    res.json({ message: 'Habit deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getHabits, createHabit, updateHabit, deleteHabit };