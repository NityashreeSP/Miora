const express = require('express');
const router = express.Router();
const {
  getSavingsGoals,
  createSavingsGoal,
  addDeposit,
  updateSavingsGoal,
  deleteSavingsGoal,
} = require('../controllers/savingsController');
const { protect } = require('../middleware/authMiddleware');

router.use(protect);
router.route('/').get(getSavingsGoals).post(createSavingsGoal);
router.post('/:id/deposits', addDeposit);
router.route('/:id').put(updateSavingsGoal).delete(deleteSavingsGoal);

module.exports = router;