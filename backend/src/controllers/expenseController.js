const Expense = require('../models/Expense');

// GET /api/expenses?type=expense|income&category=...&from=YYYY-MM-DD&to=YYYY-MM-DD
const getExpenses = async (req, res, next) => {
  try {
    const { type, category, from, to } = req.query;
    const filter = { userId: req.user._id };

    if (type) filter.type = type;
    if (category) filter.category = category;
    if (from || to) {
      filter.date = {};
      if (from) filter.date.$gte = new Date(from);
      if (to) filter.date.$lte = new Date(`${to}T23:59:59.999Z`);
    }

    const expenses = await Expense.find(filter).sort({ date: -1, createdAt: -1 });
    res.json(expenses);
  } catch (error) {
    next(error);
  }
};

// GET /api/expenses/summary?month=12&year=2026
const getExpenseSummary = async (req, res, next) => {
  try {
    const now = new Date();
    const year = parseInt(req.query.year, 10) || now.getFullYear();
    const month = parseInt(req.query.month, 10) || now.getMonth() + 1;

    const start = new Date(year, month - 1, 1);
    const end = new Date(year, month, 0, 23, 59, 59, 999);

    const records = await Expense.find({
      userId: req.user._id,
      date: { $gte: start, $lte: end },
    });

    let totalIncome = 0;
    let totalExpense = 0;
    const categoryBreakdown = {};

    records.forEach((r) => {
      if (r.type === 'income') {
        totalIncome += r.amount;
      } else {
        totalExpense += r.amount;
        categoryBreakdown[r.category] = (categoryBreakdown[r.category] || 0) + r.amount;
      }
    });

    res.json({
      month,
      year,
      totalIncome,
      totalExpense,
      balance: totalIncome - totalExpense,
      categoryBreakdown,
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/expenses
const createExpense = async (req, res, next) => {
  try {
    const expense = await Expense.create({ ...req.body, userId: req.user._id });
    res.status(201).json(expense);
  } catch (error) {
    next(error);
  }
};

// PUT /api/expenses/:id
const updateExpense = async (req, res, next) => {
  try {
    const expense = await Expense.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!expense) return res.status(404).json({ message: 'Expense record not found' });
    res.json(expense);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/expenses/:id
const deleteExpense = async (req, res, next) => {
  try {
    const expense = await Expense.findOneAndDelete({ _id: req.params.id, userId: req.user._id });
    if (!expense) return res.status(404).json({ message: 'Expense record not found' });
    res.json({ message: 'Expense record deleted' });
  } catch (error) {
    next(error);
  }
};

// In expenseController.js
const getExpenseReport = async (req, res, next) => {
  try {
    const { period = 'month', date } = req.query; // 'day' | 'week' | 'month'
    const base = date ? new Date(date) : new Date();
    let start, end;

    if (period === 'day') {
      start = new Date(base.getFullYear(), base.getMonth(), base.getDate());
      end = new Date(base.getFullYear(), base.getMonth(), base.getDate() + 1);
    } else if (period === 'week') {
      // Monday-start week
      const day = base.getDay() || 7;
      start = new Date(base.getFullYear(), base.getMonth(), base.getDate() - (day - 1));
      end = new Date(start.getFullYear(), start.getMonth(), start.getDate() + 7);
    } else {
      start = new Date(base.getFullYear(), base.getMonth(), 1);
      end = new Date(base.getFullYear(), base.getMonth() + 1, 1);
    }

    const expenses = await Expense.find({
      userId: req.user._id,
      date: { $gte: start, $lt: end },
    }).sort({ date: -1 });

    const total = expenses.reduce((sum, e) => sum + (Number(e.amount) || 0), 0);
    const byCategory = {};
    for (const e of expenses) {
      const cat = e.category || 'Other';
      byCategory[cat] = (byCategory[cat] || 0) + (Number(e.amount) || 0);
    }

    res.json({ period, start, end, total, count: expenses.length, byCategory, expenses });
  } catch (err) {
    next(err);
  }
};

module.exports = {
  getExpenses,
  getExpenseSummary,
  createExpense,
  updateExpense,
  deleteExpense,
  getExpenseReport,
};