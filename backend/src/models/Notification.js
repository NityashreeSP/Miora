const mongoose = require('mongoose');

const notificationSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    title: { type: String, required: [true, 'Title is required'], trim: true },
    message: { type: String, default: '', trim: true },
    type: {
      type: String,
      enum: ['task', 'habit', 'routine', 'remember', 'finance', 'system'],
      default: 'system',
    },
    relatedId: { type: mongoose.Schema.Types.ObjectId, default: null },
    scheduledFor: { type: Date, default: Date.now },
    isRead: { type: Boolean, default: false },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Notification', notificationSchema);