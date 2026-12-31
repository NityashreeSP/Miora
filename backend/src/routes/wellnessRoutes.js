const express = require('express');
const router = express.Router();
const WellnessLog = require('../models/WellnessLog');
const { protect } = require('../middleware/authMiddleware');
const { getWellnessHistory } = require('../controllers/routineController');

function todayKey() {
  const now = new Date();
  const y = now.getFullYear();
  const m = String(now.getMonth() + 1).padStart(2, '0');
  const d = String(now.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

router.use(protect);

// GET /api/wellness/today
router.get('/today', async (req, res, next) => {
  try {
    const key = todayKey();
    const log = await WellnessLog.findOneAndUpdate(
      { userId: req.user._id, dateKey: key },
      { $setOnInsert: { userId: req.user._id, dateKey: key } },
      { returnDocument: 'after', upsert: true }
    );
    res.json(log);
  } catch (err) {
    next(err);
  }
});

// PUT & POST /api/wellness/today (update water, sleep, workout, mood, notes)
async function upsertToday(req, res, next) {
  try {
    const key = todayKey();
    const allowed = ['waterMl', 'waterGoalMl', 'sleepHours', 'workoutMinutes', 'mood', 'notes'];
    const update = {};
    for (const k of allowed) {
      if (req.body[k] !== undefined) update[k] = req.body[k];
    }
    const log = await WellnessLog.findOneAndUpdate(
      { userId: req.user._id, dateKey: key },
      { $set: update, $setOnInsert: { userId: req.user._id, dateKey: key } },
      { returnDocument: 'after', upsert: true }
    );
    res.json(log);
  } catch (err) {
    next(err);
  }
}

router.put('/today', upsertToday);
router.post('/today', upsertToday);

// GET /api/wellness/history (returns every saved day, newest first)
router.get('/history', getWellnessHistory);

module.exports = router;