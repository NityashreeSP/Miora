const SavingsGoal = require('../models/SavingsGoal');

// GET /api/savings
const getSavingsGoals = async (req, res, next) => {
  try {
    const goals = await SavingsGoal.find({ userId: req.user._id }).sort({ createdAt: -1 });
    res.json(goals);
  } catch (error) {
    next(error);
  }
};

// POST /api/savings
const createSavingsGoal = async (req, res, next) => {
  try {
    const goal = await SavingsGoal.create({ ...req.body, userId: req.user._id });
    res.status(201).json(goal);
  } catch (error) {
    next(error);
  }
};

// POST /api/savings/:id/deposits
const addDeposit = async (req, res, next) => {
  try {
    const { amount, note, date } = req.body;
    if (!amount || amount <= 0) {
      return res.status(400).json({ message: 'Deposit amount must be greater than 0' });
    }

    const goal = await SavingsGoal.findOne({ _id: req.params.id, userId: req.user._id });
    if (!goal) return res.status(404).json({ message: 'Savings goal not found' });

    goal.deposits.push({ amount, note: note || '', date: date || new Date() });
    goal.currentAmount += Number(amount);
    await goal.save();

    res.json(goal);
  } catch (error) {
    next(error);
  }
};

// PUT /api/savings/:id
const updateSavingsGoal = async (req, res, next) => {
  try {
    const goal = await SavingsGoal.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!goal) return res.status(404).json({ message: 'Savings goal not found' });
    res.json(goal);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/savings/:id
const deleteSavingsGoal = async (req, res, next) => {
  try {
    const goal = await SavingsGoal.findOneAndDelete({ _id: req.params.id, userId: req.user._id });
    if (!goal) return res.status(404).json({ message: 'Savings goal not found' });
    res.json({ message: 'Savings goal deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getSavingsGoals,
  createSavingsGoal,
  addDeposit,
  updateSavingsGoal,
  deleteSavingsGoal,
};