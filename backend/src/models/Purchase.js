const mongoose = require('mongoose');

const purchaseSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    productName: { type: String, required: [true, 'Product name is required'], trim: true },
    price: { type: Number, required: [true, 'Price is required'], min: 0 },
    purchaseDate: { type: Date, default: Date.now },
    category: { type: String, default: 'General', trim: true },
    warrantyInfo: { type: String, default: '', trim: true },
    receiptUrl: { type: String, default: '' }, // storage reference
    returnDeadline: { type: Date, default: null },
    status: {
      type: String,
      enum: ['planned', 'purchased', 'cancelled'],
      default: 'purchased',
    },
    linkedExpenseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Expense', default: null },
    notes: { type: String, default: '', trim: true },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Purchase', purchaseSchema);