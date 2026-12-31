const express = require('express');
const cors = require('cors');

const authRoutes = require('./routes/authRoutes');
const userRoutes = require('./routes/userRoutes');
const errorHandler = require('./middleware/errorMiddleware');
const journalRoutes = require('./routes/journalRoutes');
const noteRoutes = require('./routes/noteRoutes');
const documentRoutes = require('./routes/documentRoutes');
const routineRoutes = require('./routes/routineRoutes');
const memoryRoutes = require('./routes/memoryRoutes');
const app = express();
const taskRoutes = require('./routes/taskRoutes');
const habitRoutes = require('./routes/habitRoutes');
const habitLogRoutes = require('./routes/habitLogRoutes');
const rememberRoutes = require('./routes/rememberRoutes');
const expenseRoutes = require('./routes/expenseRoutes');
const savingsRoutes = require('./routes/savingsRoutes');
const purchaseRoutes = require('./routes/purchaseRoutes');
const dashboardRoutes = require('./routes/dashboardRoutes');
const monthlyReportRoutes = require('./routes/monthlyReportRoutes');
const notificationRoutes = require('./routes/notificationRoutes');
app.use(cors());
app.use(express.json({ limit: '15mb' }));
app.use(express.urlencoded({ extended: true }));
app.use('/api/tasks', taskRoutes);
app.use('/api/wellness', require('./routes/wellnessRoutes'));
app.use('/api/habits', habitRoutes);
app.use('/api/habit-logs', habitLogRoutes);
app.use('/api/remember', rememberRoutes);
// Health check
app.get('/', (req, res) => {
  res.json({ status: 'ok', message: 'MyApp API is running' });
});
app.use('/api/expenses', expenseRoutes);
app.use('/api/savings', savingsRoutes);
app.use('/api/purchases', purchaseRoutes);
app.use('/api/journal', journalRoutes);
app.use('/api/notes', noteRoutes);
app.use('/api/documents', documentRoutes);
app.use('/api/routines', routineRoutes);
app.use('/api/memories', memoryRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/monthly-reports', monthlyReportRoutes);
app.use('/api/notifications', notificationRoutes);
// Core routes
app.use('/api/auth', authRoutes);
app.use('/api/user', userRoutes);

// 404 handler
app.use((req, res) => {
  res.status(404).json({ message: `Route not found: ${req.originalUrl}` });
});

// Global error handler
app.use(errorHandler);

module.exports = app;