const User = require('../models/User');

// GET /api/user/profile
const getProfile = async (req, res, next) => {
  try {
    const user = await User.findById(req.user._id);
    res.json(user);
  } catch (error) {
    next(error);
  }
};

// PUT /api/user/profile
const updateProfile = async (req, res, next) => {
  try {
    const allowedFields = [
      'name',
      'bio',
      'homeHeroPhoto',
      'profileCoverPhoto',
      'themeMode',
      'biometricEnabled',
    ];

    const updates = {};
    allowedFields.forEach((field) => {
      if (req.body[field] !== undefined) {
        updates[field] = req.body[field];
      }
    });

    const user = await User.findByIdAndUpdate(req.user._id, updates, {
      returnDocument: 'after',
      runValidators: true,
    });

    res.json(user);
  } catch (error) {
    next(error);
  }
};

module.exports = { getProfile, updateProfile };