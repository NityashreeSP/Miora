const Task = require('../models/Task');

// GET /api/tasks?view=today|upcoming|overdue|completed|all&date=YYYY-MM-DD
const getTasks = async (req, res, next) => {
  try {
    const { view = 'all', date, category, priority } = req.query;
    const filter = { userId: req.user._id };

    if (category) filter.category = category;
    if (priority) filter.priority = priority;

    const startOfToday = new Date();
    startOfToday.setHours(0, 0, 0, 0);
    const endOfToday = new Date();
    endOfToday.setHours(23, 59, 59, 999);

    if (date) {
      const start = new Date(`${date}T00:00:00.000Z`);
      const end = new Date(`${date}T23:59:59.999Z`);
      filter.dueDate = { $gte: start, $lte: end };
    } else if (view === 'today') {
      filter.dueDate = { $gte: startOfToday, $lte: endOfToday };
    } else if (view === 'upcoming') {
      filter.dueDate = { $gt: endOfToday };
      filter.isCompleted = false;
    } else if (view === 'overdue') {
      filter.dueDate = { $lt: startOfToday };
      filter.isCompleted = false;
    } else if (view === 'completed') {
      filter.isCompleted = true;
    }

    const tasks = await Task.find(filter).sort({ isCompleted: 1, dueDate: 1, createdAt: -1 });
    res.json(tasks);
  } catch (error) {
    next(error);
  }
};

// POST /api/tasks
const createTask = async (req, res, next) => {
  try {
    const task = await Task.create({ ...req.body, userId: req.user._id });
    res.status(201).json(task);
  } catch (error) {
    next(error);
  }
};

// GET /api/tasks/:id
const getTaskById = async (req, res, next) => {
  try {
    const task = await Task.findOne({ _id: req.params.id, userId: req.user._id });
    if (!task) return res.status(404).json({ message: 'Task not found' });
    res.json(task);
  } catch (error) {
    next(error);
  }
};

// PUT /api/tasks/:id
const updateTask = async (req, res, next) => {
  try {
    const updates = { ...req.body };
    if (updates.isCompleted === true && !updates.completedAt) {
      updates.completedAt = new Date();
    } else if (updates.isCompleted === false) {
      updates.completedAt = null;
    }

    const task = await Task.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      updates,
      { returnDocument: 'after', runValidators: true }
    );
    if (!task) return res.status(404).json({ message: 'Task not found' });
    res.json(task);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/tasks/:id
const deleteTask = async (req, res, next) => {
  try {
    const task = await Task.findOneAndDelete({ _id: req.params.id, userId: req.user._id });
    if (!task) return res.status(404).json({ message: 'Task not found' });
    res.json({ message: 'Task deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getTasks, createTask, getTaskById, updateTask, deleteTask };