const Routine = require('../models/Routine');
const WellnessLog = require('../models/WellnessLog');

// GET /api/routines
const getRoutines = async (req, res, next) => {
  try {
    const routines = await Routine.find({ userId: req.user._id, isActive: true }).sort({
      createdAt: -1,
    });
    res.json(routines);
  } catch (error) {
    next(error);
  }
};

// POST /api/routines
const createRoutine = async (req, res, next) => {
  try {
    const routine = await Routine.create({ ...req.body, userId: req.user._id });
    res.status(201).json(routine);
  } catch (error) {
    next(error);
  }
};

// PUT /api/routines/:id
const updateRoutine = async (req, res, next) => {
  try {
    const routine = await Routine.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!routine) return res.status(404).json({ message: 'Routine not found' });
    res.json(routine);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/routines/:id
const deleteRoutine = async (req, res, next) => {
  try {
    const routine = await Routine.findOneAndDelete({ _id: req.params.id, userId: req.user._id });
    if (!routine) return res.status(404).json({ message: 'Routine not found' });
    res.json({ message: 'Routine deleted' });
  } catch (error) {
    next(error);
  }
};

// GET /api/routines/wellness?from=YYYY-MM-DD&to=YYYY-MM-DD
const getWellnessLogs = async (req, res, next) => {
  try {
    const { from, to } = req.query;
    const filter = { userId: req.user._id };
    if (from || to) {
      filter.date = {};
      if (from) filter.date.$gte = from;
      if (to) filter.date.$lte = to;
    }

    const logs = await WellnessLog.find(filter).sort({ date: -1 });
    res.json(logs);
  } catch (error) {
    next(error);
  }
};

// POST /api/routines/wellness  (upsert by date: "YYYY-MM-DD")
const upsertWellnessLog = async (req, res, next) => {
  try {
    const { date, ...data } = req.body;
    if (!date) return res.status(400).json({ message: 'date (YYYY-MM-DD) is required' });

    const log = await WellnessLog.findOneAndUpdate(
      { userId: req.user._id, date },
      { ...data, userId: req.user._id, date },
      { returnDocument: 'after', upsert: true, runValidators: true }
    );
    res.json(log);
  } catch (error) {
    next(error);
  }
};

// GET /api/wellness/history (returns every saved day, newest first)
const getWellnessHistory = async (req, res, next) => {
  try {
    const history = await WellnessLog.find({ userId: req.user._id })
      .sort({ dateKey: -1 }); // newest date first, no limit

    res.json(history);
  } catch (err) {
    next(err);
  }
};

module.exports = {
  getRoutines,
  createRoutine,
  updateRoutine,
  deleteRoutine,
  getWellnessLogs,
  upsertWellnessLog,
  getWellnessHistory,
};