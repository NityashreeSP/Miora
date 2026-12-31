const mongoose = require('mongoose');

const documentSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    name: { type: String, required: [true, 'Document name is required'], trim: true },
    folder: {
      type: String,
      default: 'Personal',
      trim: true,
    }, // Education, Career, Finance, Identity, Certificates, Personal
    category: { type: String, default: 'General', trim: true },
    description: { type: String, default: '', trim: true },
    fileUrl: { type: String, required: [true, 'File storage reference is required'] },
    fileType: {
      type: String,
      enum: ['pdf', 'image', 'video', 'other'],
      default: 'pdf',
    },
    mimeType: { type: String, default: '' },
    sizeBytes: { type: Number, default: 0 },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Document', documentSchema);