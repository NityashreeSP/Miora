const mongoose = require('mongoose');

const subtaskSchema = new mongoose.Schema(
  {
    title: { type: String, required: true, trim: true },
    isCompleted: { type: Boolean, default: false },
  },
  { _id: true }
);

const taskSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    title: { type: String, required: [true, 'Task title is required'], trim: true },
    description: { type: String, default: '', trim: true },
    priority: { type: String, enum: ['low', 'medium', 'high'], default: 'medium' },
    category: { type: String, default: 'General', trim: true },
    dueDate: { type: Date, default: null },
    dueTime: { type: String, default: '' }, // e.g. "14:30"
    isCompleted: { type: Boolean, default: false },
    completedAt: { type: Date, default: null },
    recurring: {
      type: String,
      enum: ['none', 'daily', 'weekly', 'monthly'],
      default: 'none',
    },
    reminderAt: { type: Date, default: null },
    subtasks: [subtaskSchema],
  },
  { timestamps: true }
);

module.exports = mongoose.model('Task', taskSchema);