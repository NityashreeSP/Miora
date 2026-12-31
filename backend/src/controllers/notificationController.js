const Notification = require('../models/Notification');

// GET /api/notifications?unreadOnly=true
const getNotifications = async (req, res, next) => {
  try {
    const filter = { userId: req.user._id };
    if (req.query.unreadOnly === 'true') filter.isRead = false;

    const notifications = await Notification.find(filter).sort({ scheduledFor: -1 });
    res.json(notifications);
  } catch (error) {
    next(error);
  }
};

// POST /api/notifications
const createNotification = async (req, res, next) => {
  try {
    const notification = await Notification.create({ ...req.body, userId: req.user._id });
    res.status(201).json(notification);
  } catch (error) {
    next(error);
  }
};

// PATCH /api/notifications/:id/read
const markAsRead = async (req, res, next) => {
  try {
    const notification = await Notification.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      { isRead: true },
      { returnDocument: 'after' }
    );
    if (!notification) return res.status(404).json({ message: 'Notification not found' });
    res.json(notification);
  } catch (error) {
    next(error);
  }
};

// PATCH /api/notifications/read-all
const markAllAsRead = async (req, res, next) => {
  try {
    await Notification.updateMany({ userId: req.user._id, isRead: false }, { isRead: true });
    res.json({ message: 'All notifications marked as read' });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/notifications/:id
const deleteNotification = async (req, res, next) => {
  try {
    const notification = await Notification.findOneAndDelete({
      _id: req.params.id,
      userId: req.user._id,
    });
    if (!notification) return res.status(404).json({ message: 'Notification not found' });
    res.json({ message: 'Notification deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getNotifications,
  createNotification,
  markAsRead,
  markAllAsRead,
  deleteNotification,
};