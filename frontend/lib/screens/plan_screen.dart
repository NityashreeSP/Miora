import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/api_service.dart';
import '../core/app_theme.dart';

typedef JsonMap = Map<String, dynamic>;

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  int _tab = 1; // 0: Tasks, 1: Calendar, 2: Habits
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime.now();
  List<JsonMap> _tasks = [];
  List<JsonMap> _habits = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.get('/tasks'),
        ApiService.get('/habits'),
      ]);
      if (mounted) {
        setState(() {
          _tasks = results[0] is List
              ? (results[0] as List<dynamic>).map((e) => JsonMap.from(e as Map)).toList()
              : <JsonMap>[];
          _habits = results[1] is List
              ? (results[1] as List<dynamic>).map((e) => JsonMap.from(e as Map)).toList()
              : <JsonMap>[];
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  List<JsonMap> _tasksForDay(DateTime day) {
    return _tasks.where((t) {
      final raw = t['dueDate'];
      if (raw == null) return false;
      final dt = DateTime.tryParse(raw.toString())?.toLocal();
      return dt != null && _sameDay(dt, day);
    }).toList();
  }

  Future<void> _taskDialog({JsonMap? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final isEdit = existing != null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(isEdit ? 'Edit Task' : 'New Task', style: GoogleFonts.fraunces()),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'Task title'), autofocus: true),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, decoration: const InputDecoration(hintText: 'Notes (optional)'), maxLines: 2),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(isEdit ? 'Update' : 'Add')),
        ],
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      try {
        if (isEdit) {
          final id = existing['_id'].toString();
          await ApiService.put('/tasks/$id', {
            'title': titleCtrl.text.trim(),
            'description': descCtrl.text.trim(),
          });
        } else {
          await ApiService.post('/tasks', {
            'title': titleCtrl.text.trim(),
            'description': descCtrl.text.trim(),
            'dueDate': _selectedDate.toIso8601String(),
          });
        }
        _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  Future<void> _toggleTask(JsonMap task) async {
    final id = task['_id'].toString();
    final next = !(task['isCompleted'] == true);
    setState(() => task['isCompleted'] = next);
    try {
      await ApiService.put('/tasks/$id', {'isCompleted': next});
    } catch (_) {
      _loadData();
    }
  }

  Future<void> _deleteTask(JsonMap task) async {
    final id = task['_id'].toString();
    setState(() => _tasks.removeWhere((t) => t['_id'].toString() == id));
    try {
      await ApiService.delete('/tasks/$id');
    } catch (_) {
      _loadData();
    }
  }

  Future<void> _habitDialog({JsonMap? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final isEdit = existing != null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(isEdit ? 'Edit Habit' : 'New Habit', style: GoogleFonts.fraunces()),
        content: SizedBox(
          width: 380,
          child: TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'Habit name'), autofocus: true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(isEdit ? 'Update' : 'Add')),
        ],
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      try {
        if (isEdit) {
          await ApiService.put('/habits/${existing['_id']}', {'title': titleCtrl.text.trim()});
        } else {
          await ApiService.post('/habits', {'title': titleCtrl.text.trim()});
        }
        _loadData();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deleteHabit(JsonMap habit) async {
    final id = habit['_id'].toString();
    setState(() => _habits.removeWhere((h) => h['_id'].toString() == id));
    try {
      await ApiService.delete('/habits/$id');
    } catch (_) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.charcoal : AppColors.ivory;
    final accent = isDark ? AppColors.peachDark : AppColors.sage;
    final fabFg = isDark ? AppColors.charcoal : Colors.white;

    return Scaffold(
      backgroundColor: bg,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: _tab == 2 ? () => _habitDialog() : () => _taskDialog(),
        backgroundColor: accent,
        foregroundColor: fabFg,
        icon: const Icon(Icons.add_rounded),
        label: Text(_tab == 2 ? 'Add Habit' : 'Add Task'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 760;
                return RefreshIndicator(
                  color: accent,
                  onRefresh: _loadData,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 18, isWide ? 28 : 16, 96),
                    children: [
                      Text(
                        'Plan & Calendar',
                        style: GoogleFonts.fraunces(
                          fontSize: isWide ? 32 : 26,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.inkDark : AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _TabPill(label: 'Tasks', selected: _tab == 0, isDark: isDark, onTap: () => setState(() => _tab = 0)),
                          _TabPill(label: 'Calendar', selected: _tab == 1, isDark: isDark, onTap: () => setState(() => _tab = 1)),
                          _TabPill(label: 'Habits', selected: _tab == 2, isDark: isDark, onTap: () => setState(() => _tab = 2)),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text('Error: $_error', style: const TextStyle(color: Colors.redAccent)),
                        ),
                      if (_loading && _tasks.isEmpty && _habits.isEmpty)
                        Padding(padding: const EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: accent)))
                      else if (_tab == 1)
                        _buildCalendarView(isDark, isWide)
                      else if (_tab == 0)
                        _buildTaskList(_tasks, isDark, 'No tasks yet. Tap "Add Task" to create one.')
                      else
                        _buildHabitList(isDark),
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

  Widget _buildCalendarView(bool isDark, bool isWide) {
    final dayTasks = _tasksForDay(_selectedDate);
    final calendarCard = _CleanCard(
      isDark: isDark,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: _buildMonthGrid(isDark),
      ),
    );

    final dayPanel = _CleanCard(
      isDark: isDark,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat('EEE, d MMM').format(_selectedDate),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.fraunces(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _taskDialog(),
                  icon: Icon(Icons.add_rounded, size: 18, color: isDark ? AppColors.peachDark : AppColors.sage),
                  label: Text(
                    'Add',
                    style: GoogleFonts.manrope(
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.peachDark : AppColors.sage,
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 20, color: isDark ? AppColors.borderDark : AppColors.borderLight),
            if (dayTasks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No tasks scheduled for this day.',
                  style: GoogleFonts.manrope(color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk),
                ),
              )
            else
              ...dayTasks.map((t) => _taskTile(t, isDark)),
          ],
        ),
      ),
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(flex: 5, child: calendarCard),
          const SizedBox(width: 18),
          Flexible(flex: 6, child: dayPanel),
        ],
      );
    }

    return Column(
      children: [
        calendarCard,
        const SizedBox(height: 14),
        dayPanel,
      ],
    );
  }

  Widget _buildMonthGrid(bool isDark) {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final startOffset = (firstDay.weekday - 1) % 7; // Mon = 0
    final totalCells = startOffset + daysInMonth;
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final accent = isDark ? AppColors.peachDark : AppColors.sage;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: Icon(Icons.chevron_left_rounded, color: accent),
              onPressed: () => setState(() => _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1)),
            ),
            Expanded(
              child: Text(
                DateFormat('MMMM yyyy').format(_focusedMonth),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              icon: Icon(Icons.chevron_right_rounded, color: accent),
              onPressed: () => setState(() => _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: labels
              .map((l) => Expanded(
                    child: Center(
                      child: Text(
                        l,
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                        ),
                      ),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: 46,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: totalCells,
          itemBuilder: (ctx, i) {
            if (i < startOffset) return const SizedBox.shrink();
            final dayNum = i - startOffset + 1;
            final date = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
            final isSelected = _sameDay(date, _selectedDate);
            final isToday = _sameDay(date, DateTime.now());
            final hasTasks = _tasksForDay(date).isNotEmpty;

            return InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () => setState(() => _selectedDate = date),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected
                      ? accent
                      : isToday
                          ? (isDark ? AppColors.surfaceAltDark : AppColors.peach)
                          : Colors.transparent,
                  shape: BoxShape.circle,
                  border: isToday && !isSelected
                      ? Border.all(color: accent, width: 1.5)
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$dayNum',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? (isDark ? AppColors.charcoal : Colors.white)
                            : (isDark ? AppColors.inkDark : AppColors.ink),
                      ),
                    ),
                    if (hasTasks)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        width: 4.5,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (isDark ? AppColors.charcoal : Colors.white)
                              : (isDark ? AppColors.peachDark : AppColors.terracotta),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTaskList(List<JsonMap> items, bool isDark, String emptyMsg) {
    if (items.isEmpty) {
      return _CleanCard(
        isDark: isDark,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              emptyMsg,
              style: GoogleFonts.manrope(color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk),
            ),
          ),
        ),
      );
    }
    return _CleanCard(
      isDark: isDark,
      child: Column(children: items.map((t) => _taskTile(t, isDark)).toList()),
    );
  }

  Widget _taskTile(JsonMap t, bool isDark) {
    final done = t['isCompleted'] == true;
    final desc = (t['description'] ?? '').toString();
    final accent = isDark ? AppColors.peachDark : AppColors.sage;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        children: [
          Checkbox(
            value: done,
            activeColor: accent,
            checkColor: isDark ? AppColors.charcoal : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            onChanged: (_) => _toggleTask(t),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (t['title'] ?? 'Task').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w700,
                    decoration: done ? TextDecoration.lineThrough : null,
                    color: done
                        ? (isDark ? AppColors.mutedInkDark : AppColors.mutedInk)
                        : (isDark ? AppColors.inkDark : AppColors.ink),
                  ),
                ),
                if (desc.isNotEmpty)
                  Text(
                    desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      fontSize: 12.5,
                      color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _taskDialog(existing: t)),
          IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent), onPressed: () => _deleteTask(t)),
        ],
      ),
    );
  }

  Widget _buildHabitList(bool isDark) {
    if (_habits.isEmpty) {
      return _CleanCard(
        isDark: isDark,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'No habits yet. Tap "Add Habit" to start.',
              style: GoogleFonts.manrope(color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk),
            ),
          ),
        ),
      );
    }
    final tint = isDark ? AppColors.sageDark : AppColors.sage;
    return Column(
      children: _habits
          .map((h) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CleanCard(
                  isDark: isDark,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: tint.withValues(alpha: isDark ? 0.22 : 0.16),
                          child: Icon(Icons.repeat_rounded, color: tint, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            (h['title'] ?? 'Habit').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _habitDialog(existing: h)),
                        IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent), onPressed: () => _deleteHabit(h)),
                      ],
                    ),
                  ),
                ),
              ))
          .toList(),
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
        borderRadius: BorderRadius.circular(22),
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: selected ? Colors.transparent : (isDark ? AppColors.borderDark : AppColors.borderLight)),
        ),
        child: Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}
