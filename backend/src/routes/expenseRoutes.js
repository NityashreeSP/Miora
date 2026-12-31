const express = require('express');
const router = express.Router();
const {
  getExpenses,
  getExpenseSummary,
  createExpense,
  updateExpense,
  deleteExpense,
  getExpenseReport
} = require('../controllers/expenseController');
const { protect } = require('../middleware/authMiddleware');

router.use(protect);
router.get('/summary', getExpenseSummary);
router.route('/').get(getExpenses).post(createExpense);
router.get('/report', getExpenseReport);
router.route('/:id').put(updateExpense).delete(deleteExpense);

module.exports = router;