const express = require('express');
const router = express.Router();
const { getMonthlyReport, getReportHistory } = require('../controllers/monthlyReportController');
const { protect } = require('../middleware/authMiddleware');

router.use(protect);
router.get('/', getMonthlyReport);
router.get('/history', getReportHistory);

module.exports = router;