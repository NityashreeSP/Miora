import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/api_service.dart';
import '../core/app_theme.dart';

typedef JsonMap = Map<String, dynamic>;

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({super.key});

  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
  int _tab = 0; // 0: Today, 1: Routines, 2: History
  JsonMap? _todayLog;
  List<JsonMap> _routines = [];
  List<JsonMap> _history = [];
  bool _loading = true;
  bool _historyLoading = false;
  bool _historyLoaded = false;
  String? _error;

  static const int _mlPerGlass = 250;
  static const List<JsonMap> _moods = [
    {'label': 'Calm', 'emoji': '🌿'},
    {'label': 'Energized', 'emoji': '⚡'},
    {'label': 'Focused', 'emoji': '🎯'},
    {'label': 'Tired', 'emoji': '🌙'},
    {'label': 'Stressed', 'emoji': '😮‍💨'},
  ];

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
        ApiService.get('/wellness/today'),
        ApiService.get('/routines'),
      ]);
      if (mounted) {
        setState(() {
          _todayLog = results[0] is Map
              ? JsonMap.from(results[0] as Map)
              : null;
          _routines = results[1] is List
              ? (results[1] as List<dynamic>)
                  .map((e) => JsonMap.from(e as Map))
                  .toList()
              : <JsonMap>[];
        });
      }
      if (_tab == 2 && _historyLoaded) {
        await _loadHistory(force: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadHistory({bool force = false}) async {
    if (_historyLoaded && !force) return;
    setState(() => _historyLoading = true);
    try {
      final res = await ApiService.get('/wellness/history');
      if (mounted) {
        setState(() {
          _history = res is List
              ? res.map((e) => JsonMap.from(e as Map)).toList()
              : <JsonMap>[];
          _historyLoaded = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load history: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _historyLoading = false);
    }
  }

  int get _waterMl => ((_todayLog?['waterMl'] ?? 0) as num).toInt();
  int get _waterGoalMl =>
      ((_todayLog?['waterGoalMl'] ?? 2000) as num).toInt().clamp(250, 10000);
  int get _waterGlasses => (_waterMl / _mlPerGlass).round();
  int get _waterGoalGlasses => (_waterGoalMl / _mlPerGlass).round().clamp(1, 20);
  double get _sleepHours => ((_todayLog?['sleepHours'] ?? 0) as num).toDouble();
  int get _workoutMins => ((_todayLog?['workoutMinutes'] ?? 0) as num).toInt();
  String get _mood => (_todayLog?['mood'] ?? '').toString();
  String get _notes => (_todayLog?['notes'] ?? '').toString();

  double get _dailyScore {
    final waterPct = (_waterMl / _waterGoalMl).clamp(0.0, 1.0);
    final sleepPct = (_sleepHours / 8.0).clamp(0.0, 1.0);
    final workoutPct = (_workoutMins / 30.0).clamp(0.0, 1.0);
    return ((waterPct + sleepPct + workoutPct) / 3.0).clamp(0.0, 1.0);
  }

  Future<void> _updateToday({
    int? waterMl,
    double? sleep,
    int? workout,
    String? mood,
    String? notes,
  }) async {
    final nextLog = <String, dynamic>{
      ...?_todayLog,
      'waterMl': waterMl ?? _waterMl,
      'waterGoalMl': _waterGoalMl,
      'sleepHours': sleep ?? _sleepHours,
      'workoutMinutes': workout ?? _workoutMins,
      'mood': mood ?? _mood,
      'notes': notes ?? _notes,
    };
    setState(() => _todayLog = nextLog);

    try {
      final updated = await ApiService.put('/wellness/today', {
        'waterMl': nextLog['waterMl'],
        'waterGoalMl': nextLog['waterGoalMl'],
        'sleepHours': nextLog['sleepHours'],
        'workoutMinutes': nextLog['workoutMinutes'],
        'mood': nextLog['mood'],
        'notes': nextLog['notes'],
      });
      if (mounted && updated is Map) {
        setState(() => _todayLog = JsonMap.from(updated));
      }
      _historyLoaded = false;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update wellness log: $e')),
        );
      }
      _loadData();
    }
  }

  Future<void> _addRoutineDialog() async {
    final titleCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '07:00 AM');
    String period = 'morning';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text('New Routine', style: GoogleFonts.fraunces()),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration:
                    const InputDecoration(hintText: 'Routine step (e.g. Stretch)'),
                autofocus: true,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: timeCtrl,
                decoration:
                    const InputDecoration(hintText: 'Time (e.g. 07:00 AM)'),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'morning', label: Text('Morning')),
                  ButtonSegment(value: 'evening', label: Text('Evening')),
                ],
                selected: {period},
                onSelectionChanged: (s) => setDialogState(() => period = s.first),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save')),
          ],
        ),
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      try {
        final created = await ApiService.post('/routines', {
          'title': titleCtrl.text.trim(),
          'time': timeCtrl.text.trim(),
          'period': period,
          'completed': false,
        });
        if (mounted && created is Map) {
          setState(() => _routines.add(JsonMap.from(created)));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not create routine: $e')),
          );
        }
      }
    }
  }

  Future<void> _toggleRoutine(JsonMap routine) async {
    final id = routine['_id'].toString();
    final next = !(routine['completed'] == true);
    setState(() => routine['completed'] = next);
    try {
      await ApiService.put('/routines/$id', {'completed': next});
    } catch (_) {
      _loadData();
    }
  }

  Future<void> _deleteRoutine(JsonMap routine) async {
    final id = routine['_id'].toString();
    setState(() => _routines.removeWhere((r) => r['_id'].toString() == id));
    try {
      await ApiService.delete('/routines/$id');
    } catch (_) {
      _loadData();
    }
  }

  Future<void> _editSleepDialog() async {
    final ctrl = TextEditingController(text: _sleepHours.toString());
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Log Sleep', style: GoogleFonts.fraunces()),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(hintText: 'Hours slept (e.g. 7.5)'),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );
    final hrs = double.tryParse(ctrl.text.trim());
    if (saved == true && hrs != null && hrs >= 0) {
      _updateToday(sleep: hrs);
    }
  }

  Future<void> _editWorkoutDialog() async {
    final ctrl = TextEditingController(text: _workoutMins.toString());
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Log Workout', style: GoogleFonts.fraunces()),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Minutes (e.g. 30)'),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );
    final mins = int.tryParse(ctrl.text.trim());
    if (saved == true && mins != null && mins >= 0) {
      _updateToday(workout: mins);
    }
  }

  String _formatDateKey(String key) {
    final parsed = DateTime.tryParse(key);
    if (parsed == null) return key;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${weekdays[parsed.weekday - 1]}, ${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.charcoal : AppColors.ivory;
    final ink = isDark ? AppColors.inkDark : AppColors.ink;
    final accent = isDark ? AppColors.peachDark : AppColors.sage;
    final fabFg = isDark ? AppColors.charcoal : Colors.white;

    return Scaffold(
      backgroundColor: bg,
      floatingActionButton: _tab == 1
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: _addRoutineDialog,
              backgroundColor: accent,
              foregroundColor: fabFg,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Routine'),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 720;
                return RefreshIndicator(
                  color: accent,
                  onRefresh: _loadData,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      isWide ? 28 : 16,
                      18,
                      isWide ? 28 : 16,
                      96,
                    ),
                    children: [
                      Text(
                        'Wellness & Routines',
                        style: GoogleFonts.fraunces(
                          fontSize: isWide ? 32 : 26,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _TabPill(
                            label: 'Today',
                            selected: _tab == 0,
                            isDark: isDark,
                            onTap: () => setState(() => _tab = 0),
                          ),
                          _TabPill(
                            label: 'Routines',
                            selected: _tab == 1,
                            isDark: isDark,
                            onTap: () => setState(() => _tab = 1),
                          ),
                          _TabPill(
                            label: 'History',
                            selected: _tab == 2,
                            isDark: isDark,
                            onTap: () {
                              setState(() => _tab = 2);
                              _loadHistory();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Error: $_error',
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ),
                      if (_loading && _todayLog == null && _routines.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: CircularProgressIndicator(color: accent),
                          ),
                        )
                      else if (_tab == 0)
                        _buildToday(isDark, isWide)
                      else if (_tab == 1)
                        _buildRoutines(isDark)
                      else
                        _buildHistory(isDark),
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

  Widget _buildToday(bool isDark, bool isWide) {
    final scorePct = (_dailyScore * 100).round();
    final ink = isDark ? AppColors.inkDark : AppColors.ink;
    final muted = isDark ? AppColors.mutedInkDark : AppColors.mutedInk;
    final accent = isDark ? AppColors.peachDark : AppColors.sage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CleanCard(
          isDark: isDark,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                SizedBox(
                  width: 88,
                  height: 88,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 88,
                        height: 88,
                        child: CircularProgressIndicator(
                          value: _dailyScore,
                          strokeWidth: 9,
                          backgroundColor: isDark
                              ? AppColors.surfaceAltDark
                              : AppColors.surfaceAltLight,
                          color: accent,
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Text(
                        '$scorePct%',
                        style: GoogleFonts.fraunces(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        scorePct >= 80
                            ? 'Thriving today'
                            : scorePct >= 40
                                ? 'Steady rhythm'
                                : 'Gentle start',
                        style: GoogleFonts.fraunces(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${(_waterMl / 1000).toStringAsFixed(2)}L water · ${_sleepHours.toStringAsFixed(1)}h sleep · $_workoutMins min move',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          color: muted,
                        ),
                      ),
                    ],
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
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How are you feeling?',
                  style: GoogleFonts.fraunces(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _moods.map((m) {
                    final label = m['label'] as String;
                    final emoji = m['emoji'] as String;
                    final selected = _mood == label;
                    return InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => _updateToday(mood: selected ? '' : label),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? accent
                              : (isDark
                                  ? AppColors.surfaceAltDark
                                  : AppColors.surfaceAltLight),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: selected
                                ? Colors.transparent
                                : (isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight),
                          ),
                        ),
                        child: Text(
                          '$emoji  $label',
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                            color: selected
                                ? (isDark ? AppColors.charcoal : Colors.white)
                                : ink,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hydration',
                          style: GoogleFonts.fraunces(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        Text(
                          '$_waterMl / $_waterGoalMl ml  ($_waterGlasses / $_waterGoalGlasses glasses)',
                          style: GoogleFonts.manrope(
                              fontSize: 12.5, color: muted),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          onPressed: _waterMl >= _mlPerGlass
                              ? () => _updateToday(
                                  waterMl: (_waterMl - _mlPerGlass)
                                      .clamp(0, 10000))
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 18),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor:
                                isDark ? AppColors.charcoal : Colors.white,
                          ),
                          onPressed: () =>
                              _updateToday(waterMl: _waterMl + _mlPerGlass),
                          icon: const Icon(Icons.add_rounded, size: 18),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(_waterGoalGlasses, (i) {
                    final filled = i < _waterGlasses;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () =>
                          _updateToday(waterMl: (i + 1) * _mlPerGlass),
                      child: Container(
                        width: 40,
                        height: 44,
                        decoration: BoxDecoration(
                          color: filled
                              ? (isDark
                                  ? const Color(0xFF5D9FD6)
                                  : const Color(0xFF4A89C4))
                              : (isDark
                                  ? AppColors.surfaceAltDark
                                  : AppColors.surfaceAltLight),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: filled
                                ? Colors.transparent
                                : (isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight),
                          ),
                        ),
                        child: Icon(
                          Icons.water_drop_rounded,
                          size: 20,
                          color: filled ? Colors.white : muted,
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (isWide)
          Row(
            children: [
              Expanded(child: _sleepCard(isDark)),
              const SizedBox(width: 14),
              Expanded(child: _workoutCard(isDark)),
            ],
          )
        else ...[
          _sleepCard(isDark),
          const SizedBox(height: 14),
          _workoutCard(isDark),
        ],
      ],
    );
  }

  Widget _sleepCard(bool isDark) {
    final pct = (_sleepHours / 8.0).clamp(0.0, 1.0);
    final tint = isDark ? AppColors.peachDark : AppColors.terracotta;
    final ink = isDark ? AppColors.inkDark : AppColors.ink;

    return _CleanCard(
      isDark: isDark,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: _editSleepDialog,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: tint.withValues(alpha: isDark ? 0.2 : 0.14),
                    child: Icon(Icons.bedtime_outlined, color: tint, size: 20),
                  ),
                  Text(
                    'Update',
                    style: GoogleFonts.manrope(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: tint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Sleep',
                  style: GoogleFonts.fraunces(
                      fontSize: 19, fontWeight: FontWeight.w600, color: ink)),
              const SizedBox(height: 2),
              Text(
                '${_sleepHours.toStringAsFixed(1)} hrs',
                style: GoogleFonts.manrope(
                    fontSize: 22, fontWeight: FontWeight.w800, color: ink),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: pct,
                minHeight: 7,
                borderRadius: BorderRadius.circular(99),
                backgroundColor: isDark
                    ? AppColors.surfaceAltDark
                    : AppColors.surfaceAltLight,
                color: tint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _workoutCard(bool isDark) {
    final pct = (_workoutMins / 30.0).clamp(0.0, 1.0);
    final tint = isDark ? AppColors.sageDark : AppColors.sage;
    final ink = isDark ? AppColors.inkDark : AppColors.ink;

    return _CleanCard(
      isDark: isDark,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: _editWorkoutDialog,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: tint.withValues(alpha: isDark ? 0.2 : 0.14),
                    child: Icon(Icons.fitness_center_rounded,
                        color: tint, size: 20),
                  ),
                  Text(
                    'Update',
                    style: GoogleFonts.manrope(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: tint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Movement',
                  style: GoogleFonts.fraunces(
                      fontSize: 19, fontWeight: FontWeight.w600, color: ink)),
              const SizedBox(height: 2),
              Text(
                '$_workoutMins min',
                style: GoogleFonts.manrope(
                    fontSize: 22, fontWeight: FontWeight.w800, color: ink),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: pct,
                minHeight: 7,
                borderRadius: BorderRadius.circular(99),
                backgroundColor: isDark
                    ? AppColors.surfaceAltDark
                    : AppColors.surfaceAltLight,
                color: tint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoutines(bool isDark) {
    final accent = isDark ? AppColors.peachDark : AppColors.sage;
    final muted = isDark ? AppColors.mutedInkDark : AppColors.mutedInk;

    if (_routines.isEmpty) {
      return _CleanCard(
        isDark: isDark,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: Text(
              'No routines yet. Tap "Add Routine" to build your daily flow.',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(color: muted),
            ),
          ),
        ),
      );
    }

    final morning = _routines
        .where((r) => (r['period'] ?? 'morning') == 'morning')
        .toList();
    final evening =
        _routines.where((r) => r['period'] == 'evening').toList();

    Widget section(String title, IconData icon, List<JsonMap> items) {
      if (items.isEmpty) return const SizedBox.shrink();
      final doneCount = items.where((r) => r['completed'] == true).length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 4),
            child: Row(
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(width: 8),
                Text(title,
                    style: GoogleFonts.fraunces(
                        fontSize: 19, fontWeight: FontWeight.w600)),
                const Spacer(),
                Text(
                  '$doneCount / ${items.length}',
                  style: GoogleFonts.manrope(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: muted),
                ),
              ],
            ),
          ),
          ...items.map((r) {
            final done = r['completed'] == true;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CleanCard(
                isDark: isDark,
                child: ListTile(
                  leading: Checkbox(
                    value: done,
                    activeColor: accent,
                    checkColor: isDark ? AppColors.charcoal : Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                    onChanged: (_) => _toggleRoutine(r),
                  ),
                  title: Text(
                    (r['title'] ?? 'Routine').toString(),
                    style: GoogleFonts.manrope(
                      fontWeight: FontWeight.w700,
                      decoration: done ? TextDecoration.lineThrough : null,
                      color: done ? muted : null,
                    ),
                  ),
                  subtitle: Text('${r['time'] ?? ''}',
                      style: GoogleFonts.manrope(color: muted)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        size: 18, color: Colors.redAccent),
                    onPressed: () => _deleteRoutine(r),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
        ],
      );
    }

    return Column(
      children: [
        section('Morning Flow', Icons.wb_sunny_outlined, morning),
        section('Evening Wind-Down', Icons.nights_stay_outlined, evening),
      ],
    );
  }

  Widget _buildHistory(bool isDark) {
    final accent = isDark ? AppColors.peachDark : AppColors.sage;
    final muted = isDark ? AppColors.mutedInkDark : AppColors.mutedInk;

    if (_historyLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator(color: accent)),
      );
    }

    if (_history.isEmpty) {
      return _CleanCard(
        isDark: isDark,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: Text(
              'No saved history yet. Your daily logs will appear here.',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(color: muted),
            ),
          ),
        ),
      );
    }

    return Column(
      children: _history.map((log) {
        final dateKey = (log['dateKey'] ?? '').toString();
        final waterMl = ((log['waterMl'] ?? 0) as num).toInt();
        final goalMl = ((log['waterGoalMl'] ?? 2000) as num).toInt();
        final sleep = ((log['sleepHours'] ?? 0) as num).toDouble();
        final workout = ((log['workoutMinutes'] ?? 0) as num).toInt();
        final mood = (log['mood'] ?? '').toString();

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _CleanCard(
            isDark: isDark,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDateKey(dateKey),
                        style: GoogleFonts.fraunces(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (mood.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surfaceAltDark
                                : AppColors.peach,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            mood,
                            style: GoogleFonts.manrope(
                                fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _historyStat(
                          Icons.water_drop_rounded,
                          const Color(0xFF4A89C4),
                          '${(waterMl / 1000).toStringAsFixed(2)}L / ${(goalMl / 1000).toStringAsFixed(1)}L',
                        ),
                      ),
                      Expanded(
                        child: _historyStat(
                          Icons.bedtime_outlined,
                          isDark ? AppColors.peachDark : AppColors.terracotta,
                          '${sleep.toStringAsFixed(1)} hrs',
                        ),
                      ),
                      Expanded(
                        child: _historyStat(
                          Icons.fitness_center_rounded,
                          isDark ? AppColors.sageDark : AppColors.sage,
                          '$workout min',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _historyStat(IconData icon, Color color, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            value,
            style: GoogleFonts.manrope(
                fontSize: 12.5, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _CleanCard extends StatelessWidget {
  final Widget child;
  final bool isDark;

  const _CleanCard({required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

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
          border: Border.all(
            color: selected
                ? Colors.transparent
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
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

