import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/api_service.dart';
import '../core/app_theme.dart';

typedef JsonMap = Map<String, dynamic>;

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  int _tab = 0; // 0: Expenses, 1: Reports, 2: Savings, 3: Purchases
  String _period = 'month'; // 'day', 'week', 'month'
  DateTime _selectedDate = DateTime.now();
  String _search = '';
  bool _showSearch = false;

  List<JsonMap> _expenses = [];
  List<JsonMap> _savings = [];
  List<JsonMap> _purchases = [];
  bool _loading = true;
  String? _error;

  final _searchCtrl = TextEditingController();

  static const _categories = ['Food', 'Transport', 'Shopping', 'Bills', 'Health', 'Fun', 'Salary', 'General'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.get('/expenses'),
        ApiService.get('/savings'),
        ApiService.get('/purchases'),
      ]);
      if (mounted) {
        setState(() {
          _expenses = _toList(results[0]);
          _savings = _toList(results[1]);
          _purchases = _toList(results[2]);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<JsonMap> _toList(dynamic v) =>
      v is List ? v.whereType<Map>().map((e) => JsonMap.from(e)).toList() : <JsonMap>[];

  DateTime? _parseDate(JsonMap e) {
    final raw = e['date'] ?? e['createdAt'];
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  double _amount(JsonMap e) {
    final v = e['amount'];
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }

  double _numVal(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }

  bool _inSelectedPeriod(JsonMap e) {
    final dt = _parseDate(e);
    if (dt == null) return _period == 'month';
    if (_period == 'day') {
      return dt.year == _selectedDate.year &&
          dt.month == _selectedDate.month &&
          dt.day == _selectedDate.day;
    } else if (_period == 'week') {
      final start = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day)
          .subtract(Duration(days: _selectedDate.weekday - 1));
      final end = start.add(const Duration(days: 7));
      return !dt.isBefore(start) && dt.isBefore(end);
    }
    return dt.year == _selectedDate.year && dt.month == _selectedDate.month;
  }

  List<JsonMap> get _periodExpenses => _expenses.where(_inSelectedPeriod).toList();

  List<JsonMap> get _filteredExpenses {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return _periodExpenses;
    return _periodExpenses.where((e) {
      final hay = '${e['title'] ?? ''} ${e['note'] ?? ''} ${e['category'] ?? ''} ${e['type'] ?? ''}'.toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  double _sumIncome(List<JsonMap> list) =>
      list.where((e) => e['type'] == 'income').fold(0.0, (s, e) => s + _amount(e));

  double _sumSpent(List<JsonMap> list) =>
      list.where((e) => e['type'] != 'income').fold(0.0, (s, e) => s + _amount(e));

  String _periodLabel() {
    if (_period == 'day') return DateFormat('EEE, d MMM yyyy').format(_selectedDate);
    if (_period == 'week') {
      final mon = _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1));
      final sun = mon.add(const Duration(days: 6));
      return '${DateFormat('d MMM').format(mon)} – ${DateFormat('d MMM yyyy').format(sun)}';
    }
    return DateFormat('MMMM yyyy').format(_selectedDate);
  }

  void _shiftPeriod(int delta) {
    setState(() {
      if (_period == 'day') {
        _selectedDate = _selectedDate.add(Duration(days: delta));
      } else if (_period == 'week') {
        _selectedDate = _selectedDate.add(Duration(days: delta * 7));
      } else {
        _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + delta, 1);
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  IconData _catIcon(String cat) {
    switch (cat.toLowerCase()) {
      case 'food':
        return Icons.restaurant_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'bills':
        return Icons.receipt_long_rounded;
      case 'health':
        return Icons.favorite_rounded;
      case 'fun':
        return Icons.celebration_rounded;
      case 'salary':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  Color _catColor(String cat) {
    switch (cat.toLowerCase()) {
      case 'food':
        return AppColors.terracotta;
      case 'transport':
        return const Color(0xFF6B8E9B);
      case 'shopping':
        return const Color(0xFFC28E79);
      case 'bills':
        return const Color(0xFFCFA55B);
      case 'health':
        return AppColors.sage;
      case 'fun':
        return const Color(0xFFD08C8C);
      case 'salary':
        return const Color(0xFF5D8A78);
      default:
        return const Color(0xFF7D857B);
    }
  }

  // ---- CRUD DIALOGS ----

  Future<void> _expenseDialog({JsonMap? existing}) async {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: (existing?['title'] ?? existing?['note'] ?? '').toString());
    final amountCtrl = TextEditingController(text: existing != null ? '${existing['amount']}' : '');
    final noteCtrl = TextEditingController(text: (existing?['note'] ?? '').toString());
    String type = (existing?['type'] ?? 'expense').toString();
    String category = (existing?['category'] ?? 'Food').toString();
    if (!_categories.contains(category)) category = 'General';
    DateTime pickedDate = (existing != null ? _parseDate(existing) : null) ?? _selectedDate;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(isEdit ? 'Edit Entry' : 'Add Expense / Income', style: GoogleFonts.fraunces()),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'expense', label: Text('Expense'), icon: Icon(Icons.north_east, size: 16)),
                      ButtonSegment(value: 'income', label: Text('Income'), icon: Icon(Icons.south_west, size: 16)),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) => setS(() => type = s.first),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title'), autofocus: true),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Amount (₹)'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: category,
                          decoration: const InputDecoration(labelText: 'Category'),
                          items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (v) => setS(() => category = v ?? 'General'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: pickedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (d != null) setS(() => pickedDate = d);
                        },
                        icon: const Icon(Icons.calendar_today, size: 15),
                        label: Text(DateFormat('d MMM').format(pickedDate)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Note (optional)')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(isEdit ? 'Update' : 'Add')),
          ],
        ),
      ),
    );

    final amt = double.tryParse(amountCtrl.text.trim());
    if (saved == true && amt != null && amt > 0) {
      final payload = {
        'title': titleCtrl.text.trim().isEmpty ? category : titleCtrl.text.trim(),
        'note': noteCtrl.text.trim(),
        'type': type,
        'amount': amt,
        'category': category,
        'date': pickedDate.toIso8601String(),
      };
      try {
        if (isEdit) {
          await ApiService.put('/expenses/${existing['_id']}', payload);
        } else {
          await ApiService.post('/expenses', payload);
        }
        _loadData();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _savingDialog({JsonMap? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: (existing?['title'] ?? existing?['name'] ?? '').toString());
    final targetCtrl = TextEditingController(text: existing != null ? '${existing['targetAmount'] ?? ''}' : '');
    final currentCtrl = TextEditingController(text: existing != null ? '${existing['currentAmount'] ?? 0}' : '0');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Edit Saving Goal' : 'New Saving Goal', style: GoogleFonts.fraunces()),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Goal name'), autofocus: true),
              const SizedBox(height: 10),
              TextField(controller: targetCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target amount (₹)')),
              const SizedBox(height: 10),
              TextField(controller: currentCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Saved so far (₹)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(isEdit ? 'Update' : 'Add')),
        ],
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final nm = nameCtrl.text.trim();
      final payload = {
        'title': nm,
        'name': nm,
        'targetAmount': double.tryParse(targetCtrl.text.trim()) ?? 0,
        'currentAmount': double.tryParse(currentCtrl.text.trim()) ?? 0,
      };
      try {
        if (isEdit) {
          await ApiService.put('/savings/${existing['_id']}', payload);
        } else {
          await ApiService.post('/savings', payload);
        }
        _loadData();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _purchaseDialog({JsonMap? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(
      text: (existing?['productName'] ?? existing?['item'] ?? existing?['name'] ?? existing?['title'] ?? '').toString(),
    );
    final priceCtrl = TextEditingController(
      text: existing != null ? '${existing['price'] ?? existing['amount'] ?? ''}' : '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Edit Purchase' : 'New Planned Purchase', style: GoogleFonts.fraunces()),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Product / Item name'), autofocus: true),
              const SizedBox(height: 10),
              TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Estimated price (₹)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(isEdit ? 'Update' : 'Add')),
        ],
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final nm = nameCtrl.text.trim();
      final pr = double.tryParse(priceCtrl.text.trim()) ?? 0;
      final payload = {
        'productName': nm,
        'item': nm,
        'name': nm,
        'title': nm,
        'price': pr,
        'amount': pr,
      };
      try {
        if (isEdit) {
          await ApiService.put('/purchases/${existing['_id']}', payload);
        } else {
          await ApiService.post('/purchases', payload);
          if (pr > 0) {
            await ApiService.post('/expenses', {
              'title': nm,
              'note': 'Purchase',
              'type': 'expense',
              'amount': pr,
              'category': 'Shopping',
              'date': _selectedDate.toIso8601String(),
            });
          }
        }
        _loadData();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deleteItem(String endpoint, String id) async {
    try {
      await ApiService.delete('$endpoint/$id');
      _loadData();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  // ---- ANALYTICS HELPERS ----

  Map<String, double> _categoryBreakdown(List<JsonMap> list) {
    final map = <String, double>{};
    for (final e in list.where((x) => x['type'] != 'income')) {
      final cat = (e['category'] ?? 'General').toString();
      map[cat] = (map[cat] ?? 0) + _amount(e);
    }
    return map;
  }

  List<_BarPoint> _buildBarPoints(List<JsonMap> list) {
    if (_period == 'day') {
      return [
        _BarPoint('Income', _sumIncome(list), AppColors.sage),
        _BarPoint('Spent', _sumSpent(list), AppColors.terracotta),
      ];
    }
    if (_period == 'week') {
      final mon = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day)
          .subtract(Duration(days: _selectedDate.weekday - 1));
      const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      return List.generate(7, (i) {
        final day = mon.add(Duration(days: i));
        final val = list.where((e) {
          final dt = _parseDate(e);
          return e['type'] != 'income' && dt != null && DateUtils.isSameDay(dt, day);
        }).fold(0.0, (s, e) => s + _amount(e));
        return _BarPoint(labels[i], val, AppColors.terracotta);
      });
    }
    return List.generate(4, (w) {
      final start = w * 7 + 1;
      final end = w == 3 ? 31 : (w + 1) * 7;
      final val = list.where((e) {
        final dt = _parseDate(e);
        return e['type'] != 'income' && dt != null && dt.day >= start && dt.day <= end;
      }).fold(0.0, (s, e) => s + _amount(e));
      return _BarPoint('W${w + 1}', val, AppColors.terracotta);
    });
  }

  List<String> _suggestions(double income, double spent, Map<String, double> cats) {
    final tips = <String>[];
    if (income == 0 && spent == 0) {
      tips.add('Add a few income and expense entries in this $_period to unlock spending insights.');
      return tips;
    }
    final balance = income - spent;
    if (balance > 0 && income > 0) {
      final rate = ((balance / income) * 100).round();
      tips.add('You are saving $rate% of your income this $_period (₹${balance.toStringAsFixed(0)} left).');
      if (rate < 20) tips.add('Try aiming for at least 20% savings by trimming small non-essential spends.');
    } else if (balance < 0) {
      tips.add('Spending exceeds income by ₹${balance.abs().toStringAsFixed(0)} this $_period.');
    }
    if (cats.isNotEmpty && spent > 0) {
      final top = cats.entries.reduce((a, b) => a.value >= b.value ? a : b);
      final pct = ((top.value / spent) * 100).round();
      tips.add('Top category: ${top.key} at ₹${top.value.toStringAsFixed(0)} ($pct% of spending).');
    }
    final days = _period == 'day' ? 1 : (_period == 'week' ? 7 : DateTime(_selectedDate.year, _selectedDate.month + 1, 0).day);
    if (spent > 0) {
      tips.add('Average spend: ₹${(spent / days).toStringAsFixed(0)} per day.');
    }
    return tips;
  }

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.charcoal : AppColors.ivory;
    final accent = isDark ? AppColors.peachDark : AppColors.sage;
    final fabFg = isDark ? AppColors.charcoal : Colors.white;

    final pList = _periodExpenses;
    final income = _sumIncome(pList);
    final spent = _sumSpent(pList);
    final balance = income - spent;
    final savingsRate = income > 0 ? (((income - spent) / income) * 100).round() : 0;

    return Scaffold(
      backgroundColor: bg,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () {
          if (_tab == 2) {
            _savingDialog();
          } else if (_tab == 3) {
            _purchaseDialog();
          } else {
            _expenseDialog();
          }
        },
        backgroundColor: accent,
        foregroundColor: fabFg,
        icon: const Icon(Icons.add_rounded),
        label: Text(_tab == 2 ? 'New Goal' : (_tab == 3 ? 'New Item' : 'Add')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 700;
                return RefreshIndicator(
                  color: accent,
                  onRefresh: _loadData,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 18, isWide ? 28 : 16, 96),
                    children: [
                      Text('Finance Centre', style: GoogleFonts.fraunces(fontSize: isWide ? 32 : 26, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 14),

                      // Period Bar
                      _CleanCard(
                        isDark: isDark,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: ['day', 'week', 'month'].map((p) {
                                  final active = _period == p;
                                  final label = p == 'day' ? 'Day' : (p == 'week' ? 'Week' : 'Month');
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: _TabPill(
                                      label: label,
                                      selected: active,
                                      isDark: isDark,
                                      onTap: () => setState(() => _period = p),
                                    ),
                                  );
                                }).toList(),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(icon: const Icon(Icons.chevron_left_rounded), onPressed: () => _shiftPeriod(-1)),
                                  InkWell(
                                    onTap: _pickDate,
                                    child: Row(
                                      children: [
                                        const Icon(Icons.calendar_today_outlined, size: 15),
                                        const SizedBox(width: 6),
                                        Text(_periodLabel(), style: GoogleFonts.manrope(fontSize: 13.5, fontWeight: FontWeight.w700)),
                                      ],
                                    ),
                                  ),
                                  IconButton(icon: const Icon(Icons.chevron_right_rounded), onPressed: () => _shiftPeriod(1)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // KPI Cards
                      LayoutBuilder(
                        builder: (context, c) {
                          final cards = [
                            _StatCard('Balance', '₹${balance.toStringAsFixed(0)}', Icons.account_balance_wallet_outlined,
                                isDark ? AppColors.surfaceDark : AppColors.surfaceAltLight, isDark),
                            _StatCard('Income', '₹${income.toStringAsFixed(0)}', Icons.south_west_rounded,
                                isDark ? const Color(0xFF1A2925) : AppColors.sageSoft, isDark),
                            _StatCard('Spent', '₹${spent.toStringAsFixed(0)}', Icons.north_east_rounded,
                                isDark ? const Color(0xFF2B2220) : AppColors.peach, isDark),
                            _StatCard('Saved', '$savingsRate%', Icons.savings_outlined,
                                isDark ? AppColors.surfaceDark : AppColors.butter.withValues(alpha: 0.55), isDark),
                          ];
                          if (c.maxWidth >= 600) {
                            return Row(
                              children: [
                                for (int i = 0; i < cards.length; i++) ...[
                                  Expanded(child: cards[i]),
                                  if (i < cards.length - 1) const SizedBox(width: 10),
                                ],
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Row(children: [Expanded(child: cards[0]), const SizedBox(width: 10), Expanded(child: cards[1])]),
                              const SizedBox(height: 10),
                              Row(children: [Expanded(child: cards[2]), const SizedBox(width: 10), Expanded(child: cards[3])]),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Tabs + Search Icon button
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _TabPill(label: 'Expenses', selected: _tab == 0, isDark: isDark, onTap: () => setState(() => _tab = 0)),
                                  const SizedBox(width: 8),
                                  _TabPill(label: 'Reports & Charts', selected: _tab == 1, isDark: isDark, onTap: () => setState(() => _tab = 1)),
                                  const SizedBox(width: 8),
                                  _TabPill(label: 'Savings', selected: _tab == 2, isDark: isDark, onTap: () => setState(() => _tab = 2)),
                                  const SizedBox(width: 8),
                                  _TabPill(label: 'Purchases', selected: _tab == 3, isDark: isDark, onTap: () => setState(() => _tab = 3)),
                                ],
                              ),
                            ),
                          ),
                          if (_tab == 0)
                            IconButton(
                              tooltip: 'Search',
                              icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded),
                              onPressed: () {
                                setState(() {
                                  _showSearch = !_showSearch;
                                  if (!_showSearch) {
                                    _searchCtrl.clear();
                                    _search = '';
                                  }
                                });
                              },
                            ),
                        ],
                      ),

                      if (_tab == 0 && _showSearch) ...[
                        const SizedBox(height: 10),
                        _CleanCard(
                          isDark: isDark,
                          child: TextField(
                            controller: _searchCtrl,
                            autofocus: true,
                            onChanged: (v) => setState(() => _search = v),
                            decoration: InputDecoration(
                              hintText: 'Search by word (title, note, category)...',
                              prefixIcon: const Icon(Icons.search_rounded, size: 20),
                              suffixIcon: _search.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear_rounded, size: 18),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _search = '');
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text('Error: $_error', style: const TextStyle(color: Colors.redAccent)),
                        ),

                      if (_loading && _expenses.isEmpty && _savings.isEmpty && _purchases.isEmpty)
                        Padding(padding: const EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: accent)))
                      else if (_tab == 0)
                        _buildExpensesTab(isDark)
                      else if (_tab == 1)
                        _buildReportsTab(isDark, pList, income, spent)
                      else if (_tab == 2)
                        _buildSavingsTab(isDark)
                      else
                        _buildPurchasesTab(isDark),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpensesTab(bool isDark) {
    final items = _filteredExpenses;
    final grouped = <String, List<JsonMap>>{};
    for (final e in items) {
      final dt = _parseDate(e);
      final key = dt != null ? DateFormat('EEE, d MMM yyyy').format(dt) : 'Undated';
      grouped.putIfAbsent(key, () => []).add(e);
    }

    if (items.isEmpty) {
      return _CleanCard(
        isDark: isDark,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(_search.trim().isEmpty
                ? 'No entries for this $_period.'
                : 'No entries match "$_search".'),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: grouped.entries.map((g) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                child: Text(
                  g.key,
                  style: GoogleFonts.manrope(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                  ),
                ),
              ),
              ...g.value.map((e) {
                final isIncome = e['type'] == 'income';
                final cat = (e['category'] ?? 'General').toString();
                final title = (e['title'] ?? e['note'] ?? cat).toString();
                final id = e['_id'].toString();
                final tint = isIncome ? (isDark ? AppColors.sageDark : AppColors.sage) : _catColor(cat);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _CleanCard(
                    isDark: isDark,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: tint.withValues(alpha: isDark ? 0.22 : 0.16),
                        child: Icon(_catIcon(cat), color: tint, size: 19),
                      ),
                      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
                      subtitle: Text('$cat${(e['note'] ?? '').toString().isNotEmpty ? ' • ${e['note']}' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${isIncome ? '+' : '-'}₹${_amount(e).toStringAsFixed(0)}',
                            style: GoogleFonts.manrope(
                              fontWeight: FontWeight.w700,
                              color: isIncome ? (isDark ? AppColors.sageDark : AppColors.sage) : (isDark ? AppColors.peachDark : AppColors.terracotta),
                            ),
                          ),
                          IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _expenseDialog(existing: e)),
                          IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent), onPressed: () => _deleteItem('/expenses', id)),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          )).toList(),
    );
  }

  Widget _buildReportsTab(bool isDark, List<JsonMap> pList, double income, double spent) {
    final cats = _categoryBreakdown(pList);
    final sortedCats = cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final bars = _buildBarPoints(pList);
    final maxBar = bars.fold(0.0, (m, b) => b.value > m ? b.value : m);
    final tips = _suggestions(income, spent, cats);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CleanCard(
          isDark: isDark,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _period == 'day' ? 'Income vs Spent' : (_period == 'week' ? 'Daily Spending' : 'Weekly Spending'),
                  style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 150,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: bars.map((b) {
                      final h = maxBar > 0 ? (b.value / maxBar) * 104 : 4.0;
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            b.value > 0 ? '₹${b.value.toStringAsFixed(0)}' : '',
                            style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            width: _period == 'day' ? 56 : 26,
                            height: math.max(h, 6),
                            decoration: BoxDecoration(
                              color: b.color,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(b.label, style: GoogleFonts.manrope(fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        _CleanCard(
          isDark: isDark,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Income vs Spent Pie Chart', style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                if (income == 0 && spent == 0)
                  const Text('No data in this period yet.')
                else
                  Row(
                    children: [
                      SizedBox(
                        width: 116,
                        height: 116,
                        child: CustomPaint(
                          painter: _PiePainter(
                            segments: [
                              _ChartSeg(income, AppColors.sage),
                              _ChartSeg(spent, AppColors.terracotta),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 22),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _LegendRow(AppColors.sage, 'Income', '₹${income.toStringAsFixed(0)}'),
                            const SizedBox(height: 10),
                            _LegendRow(AppColors.terracotta, 'Spent', '₹${spent.toStringAsFixed(0)}'),
                            const SizedBox(height: 10),
                            _LegendRow(AppColors.peachDark, 'Remaining', '₹${(income - spent).toStringAsFixed(0)}'),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        _CleanCard(
          isDark: isDark,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Category Breakdown', style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                if (sortedCats.isEmpty)
                  const Text('No expenses in this period yet.')
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 110,
                        height: 110,
                        child: CustomPaint(
                          painter: _DonutPainter(
                            segments: sortedCats.map((e) => _ChartSeg(e.value, _catColor(e.key))).toList(),
                          ),
                          child: Center(
                            child: Text(
                              '₹${spent.toStringAsFixed(0)}',
                              style: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          children: sortedCats.map((entry) {
                            final ratio = spent > 0 ? (entry.value / spent).clamp(0.0, 1.0) : 0.0;
                            final pct = (ratio * 100).round();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Icon(_catIcon(entry.key), size: 15, color: _catColor(entry.key)),
                                      const SizedBox(width: 6),
                                      Expanded(child: Text(entry.key, style: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w600))),
                                      Text('₹${entry.value.toStringAsFixed(0)} ($pct%)', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 6,
                                      backgroundColor: isDark ? Colors.white12 : AppColors.borderLight,
                                      valueColor: AlwaysStoppedAnimation<Color>(_catColor(entry.key)),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        _CleanCard(
          isDark: isDark,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.lightbulb_outline_rounded, color: isDark ? AppColors.peachDark : AppColors.terracotta),
                    const SizedBox(width: 8),
                    Text('Smart Suggestions', style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 10),
                ...tips.map((t) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('•  ', style: TextStyle(fontWeight: FontWeight.bold)),
                          Expanded(child: Text(t, style: GoogleFonts.manrope(fontSize: 13.5))),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSavingsTab(bool isDark) {
    if (_savings.isEmpty) {
      return _CleanCard(isDark: isDark, child: const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No savings goals yet.'))));
    }

    final totalSaved = _savings.fold(0.0, (s, x) => s + _numVal(x['currentAmount']));
    final totalTarget = _savings.fold(0.0, (s, x) => s + _numVal(x['targetAmount']));
    final totalRemaining = math.max(0.0, totalTarget - totalSaved);

    return Column(
      children: [
        _CleanCard(
          isDark: isDark,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: CustomPaint(
                    painter: _PiePainter(
                      segments: [
                        _ChartSeg(totalSaved, AppColors.sage),
                        _ChartSeg(totalRemaining, isDark ? AppColors.borderDark : AppColors.peach),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Overall Savings', style: GoogleFonts.fraunces(fontSize: 17, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      _LegendRow(AppColors.sage, 'Saved', '₹${totalSaved.toStringAsFixed(0)}'),
                      const SizedBox(height: 4),
                      _LegendRow(isDark ? AppColors.borderDark : AppColors.peach, 'Remaining', '₹${totalRemaining.toStringAsFixed(0)}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        ..._savings.map((s) {
          final id = s['_id'].toString();
          final cur = _numVal(s['currentAmount']);
          final tgt = _numVal(s['targetAmount']);
          final remaining = math.max(0.0, tgt - cur);
          final pct = tgt > 0 ? (cur / tgt).clamp(0.0, 1.0) : 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _CleanCard(
              isDark: isDark,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: (isDark ? AppColors.sageDark : AppColors.sage).withValues(alpha: 0.2),
                          child: Icon(Icons.savings_outlined, color: isDark ? AppColors.sageDark : AppColors.sage, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text((s['title'] ?? s['name'] ?? 'Goal').toString(), style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
                              Text(
                                '₹${cur.toStringAsFixed(0)} / ₹${tgt.toStringAsFixed(0)}  (${(pct * 100).round()}%)',
                                style: GoogleFonts.manrope(fontSize: 12),
                              ),
                              Text(
                                remaining <= 0
                                    ? 'Goal reached!'
                                    : '₹${remaining.toStringAsFixed(0)} left to save',
                                style: GoogleFonts.manrope(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: remaining <= 0 ? (isDark ? AppColors.sageDark : AppColors.sage) : (isDark ? AppColors.peachDark : AppColors.terracotta),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _savingDialog(existing: s)),
                        IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent), onPressed: () => _deleteItem('/savings', id)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 7,
                        backgroundColor: isDark ? Colors.white12 : AppColors.borderLight,
                        valueColor: AlwaysStoppedAnimation<Color>(isDark ? AppColors.sageDark : AppColors.sage),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPurchasesTab(bool isDark) {
    if (_purchases.isEmpty) {
      return _CleanCard(isDark: isDark, child: const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No planned purchases yet.'))));
    }
    final tint = isDark ? AppColors.peachDark : AppColors.terracotta;
    return Column(
      children: _purchases.map((item) {
        final id = item['_id'].toString();
        final name = (item['productName'] ?? item['item'] ?? item['name'] ?? item['title'] ?? 'Item').toString();
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _CleanCard(
            isDark: isDark,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: tint.withValues(alpha: isDark ? 0.2 : 0.16),
                child: Icon(Icons.shopping_cart_outlined, color: tint, size: 18),
              ),
              title: Text(name, style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
              subtitle: Text('₹${item['price'] ?? item['amount'] ?? 0}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _purchaseDialog(existing: item)),
                  IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent), onPressed: () => _deleteItem('/purchases', id)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _BarPoint {
  final String label;
  final double value;
  final Color color;
  _BarPoint(this.label, this.value, this.color);
}

class _ChartSeg {
  final double value;
  final Color color;
  _ChartSeg(this.value, this.color);
}

class _PiePainter extends CustomPainter {
  final List<_ChartSeg> segments;
  _PiePainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold(0.0, (s, e) => s + (e.value > 0 ? e.value : 0));
    final rect = Offset.zero & size;
    if (total <= 0) {
      canvas.drawOval(rect, Paint()..color = Colors.black12);
      return;
    }
    var start = -math.pi / 2;
    for (final seg in segments) {
      if (seg.value <= 0) continue;
      final sweep = (seg.value / total) * math.pi * 2;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = seg.color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PiePainter oldDelegate) => true;
}

class _DonutPainter extends CustomPainter {
  final List<_ChartSeg> segments;
  _DonutPainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold(0.0, (s, e) => s + e.value);
    final rect = Offset.zero & size;
    const stroke = 16.0;
    final drawRect = rect.deflate(stroke / 2);
    if (total <= 0) {
      canvas.drawArc(
        drawRect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = Colors.black12
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      return;
    }
    var start = -math.pi / 2;
    for (final seg in segments) {
      final sweep = (seg.value / total) * math.pi * 2;
      canvas.drawArc(
        drawRect,
        start,
        sweep,
        false,
        Paint()
          ..color = seg.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final String value;
  const _LegendRow(this.color, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: GoogleFonts.manrope(fontSize: 13))),
        Text(value, style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;
  const _StatCard(this.label, this.value, this.icon, this.color, this.isDark);

  @override
  Widget build(BuildContext context) {
    final fg = isDark ? AppColors.inkDark : AppColors.ink;
    final sub = isDark ? AppColors.mutedInkDark : AppColors.mutedInk;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: sub),
              const SizedBox(width: 5),
              Text(label, style: GoogleFonts.manrope(fontSize: 12, color: sub, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 6),
          Text(value, style: GoogleFonts.fraunces(fontSize: 21, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }
}

class _CleanCard extends StatelessWidget {
  final Widget child;
  final bool isDark;
  const _CleanCard({required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: child,
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  const _TabPill({required this.label, required this.selected, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? AppColors.peachDark : AppColors.sage)
        : (isDark ? AppColors.surfaceDark : AppColors.surfaceAltLight);
    final fg = selected
        ? (isDark ? AppColors.charcoal : Colors.white)
        : (isDark ? AppColors.mutedInkDark : AppColors.mutedInk);

    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: selected ? Colors.transparent : (isDark ? AppColors.borderDark : AppColors.borderLight)),
        ),
        child: Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}
