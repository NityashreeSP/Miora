const express = require('express');
const router = express.Router();
const { toggleHabitLog, getHabitLogs } = require('../controllers/habitLogController');
const { protect } = require('../middleware/authMiddleware');

router.use(protect);
router.get('/', getHabitLogs);
router.post('/toggle', toggleHabitLog);

module.exports = router;