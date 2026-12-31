const express = require('express');
const router = express.Router();
const { getMemories, createMemory, updateMemory, deleteMemory } = require('../controllers/memoryController');
const { protect } = require('../middleware/authMiddleware');

router.use(protect);
router.route('/').get(getMemories).post(createMemory);
router.route('/:id').put(updateMemory).delete(deleteMemory);

module.exports = router;