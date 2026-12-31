const Purchase = require('../models/Purchase');
const Expense = require('../models/Expense');

// GET /api/purchases?status=planned|purchased|cancelled
const getPurchases = async (req, res, next) => {
  try {
    const filter = { userId: req.user._id };
    if (req.query.status) filter.status = req.query.status;

    const purchases = await Purchase.find(filter).sort({ purchaseDate: -1, createdAt: -1 });
    res.json(purchases);
  } catch (error) {
    next(error);
  }
};

// POST /api/purchases
// Pass { addToExpenses: true, paymentMethod: 'upi' } to auto-create an Expense entry
const createPurchase = async (req, res, next) => {
  try {
    const { addToExpenses, paymentMethod, ...purchaseData } = req.body;

    const purchase = await Purchase.create({
      ...purchaseData,
      userId: req.user._id,
    });

    if (addToExpenses && purchase.status === 'purchased') {
      const expense = await Expense.create({
        userId: req.user._id,
        type: 'expense',
        amount: purchase.price,
        category: purchase.category,
        paymentMethod: paymentMethod || 'upi',
        description: `Purchase: ${purchase.productName}`,
        date: purchase.purchaseDate,
        linkedPurchaseId: purchase._id,
      });

      purchase.linkedExpenseId = expense._id;
      await purchase.save();
    }

    res.status(201).json(purchase);
  } catch (error) {
    next(error);
  }
};

// PUT /api/purchases/:id
const updatePurchase = async (req, res, next) => {
  try {
    const purchase = await Purchase.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      req.body,
      { returnDocument: 'after', runValidators: true }
    );
    if (!purchase) return res.status(404).json({ message: 'Purchase not found' });
    res.json(purchase);
  } catch (error) {
    next(error);
  }
};

// DELETE /api/purchases/:id
const deletePurchase = async (req, res, next) => {
  try {
    const purchase = await Purchase.findOneAndDelete({
      _id: req.params.id,
      userId: req.user._id,
    });
    if (!purchase) return res.status(404).json({ message: 'Purchase not found' });
    res.json({ message: 'Purchase deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getPurchases, createPurchase, updatePurchase, deletePurchase };