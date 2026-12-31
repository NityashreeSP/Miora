import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/api_service.dart';
import '../core/app_theme.dart';
import 'memory_lane_screen.dart';
import 'wellness_screen.dart';
import 'documents_screen.dart';

typedef JsonMap = Map<String, dynamic>;

class HomeScreen extends StatefulWidget {
  final VoidCallback? onOpenCalendar;
  final VoidCallback? onOpenFinances;
  final VoidCallback? onOpenJournal;
  final ValueChanged<int>? onNavigateTab;
  const HomeScreen({super.key, this.onOpenCalendar, this.onOpenFinances, this.onOpenJournal, this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<JsonMap> _tasks = [], _notes = [], _memories = [];
  String? _photo;
  String _filter = 'All';
  String _name = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<JsonMap> _maps(dynamic v) =>
      v is List ? v.map((e) => JsonMap.from(e as Map)).toList() : <JsonMap>[];

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([ApiService.get('/tasks'), ApiService.get('/memories')]);

      var notes = <JsonMap>[];
      try {
        notes = _maps(await ApiService.get('/remember/notes'));
      } catch (_) {
        try {
          notes = _maps(await ApiService.get('/documents')).where((d) {
            final t = (d['type'] ?? d['category'] ?? '').toString().toLowerCase();
            return t == 'remember' || t == 'note' || t == 'pin';
          }).toList();
        } catch (_) {}
      }

      var name = '';
      try {
        dynamic res;
        try {
          res = await ApiService.get('/user/profile');
        } catch (_) {
          res = await ApiService.get('/auth/me');
        }
        if (res is Map) {
          final d = res['user'] is Map ? res['user'] as Map : res;
          name = (d['name'] ?? d['fullName'] ?? d['username'] ?? '').toString().trim();
        }
      } catch (_) {}

      final now = DateTime.now();
      final today = _maps(results[0]).where((t) {
        final dt = DateTime.tryParse((t['dueDate'] ?? t['date'] ?? '').toString())?.toLocal();
        return dt != null && DateUtils.isSameDay(dt, now);
      }).toList();

      final memories = _maps(results[1]);
      final photos = <String>[
        for (final m in memories)
          if ((m['collectionName'] ?? '').toString().trim().toLowerCase() == 'dashboard' && m['media'] is List)
            for (final i in m['media'] as List)
              if (i is Map && (i['url'] ?? '').toString().isNotEmpty) i['url'].toString(),
      ];

      if (mounted) {
        setState(() {
          _tasks = today;
          _notes = notes.take(4).toList();
          _memories = memories.take(3).toList();
          _photo = photos.isEmpty ? null : photos[Random().nextInt(photos.length)];
          if (name.isNotEmpty) _name = name;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(JsonMap task) async {
    final id = task['_id']?.toString();
    if (id == null) return;
    final next = task['isCompleted'] != true;
    setState(() => task['isCompleted'] = next);
    try {
      await ApiService.put('/tasks/$id', {'isCompleted': next});
    } catch (_) {
      if (mounted) setState(() => task['isCompleted'] = !next);
    }
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen)).then((_) => _load());

  void _openNotes() => _open(const DocumentsScreen(initialTab: 1, isolated: true));

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? AppColors.charcoal : AppColors.ivory;
    final card = dark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = dark ? AppColors.borderDark : AppColors.borderLight;
    final text = dark ? AppColors.inkDark : AppColors.ink;
    final muted = dark ? AppColors.mutedInkDark : AppColors.mutedInk;
    final accent = dark ? AppColors.peachDark : AppColors.sage;
    final accentSoft = dark ? AppColors.surfaceAltDark : AppColors.sageSoft;
    final chipActiveFg = dark ? AppColors.charcoal : Colors.white;

    final now = DateTime.now();
    final hello = now.hour < 12 ? 'Good morning' : now.hour < 17 ? 'Good afternoon' : 'Good evening';
    final done = _tasks.where((t) => t['isCompleted'] == true).length;
    final score = _tasks.isEmpty ? 0.0 : done / _tasks.length;
    final shown = _tasks.where((t) => _filter == 'All' || (t['isCompleted'] == true) == (_filter == 'Done')).toList();

    TextStyle head(double s, [Color? c]) =>
        GoogleFonts.fraunces(fontSize: s, fontWeight: FontWeight.w600, color: c ?? text, height: 1.15);
    TextStyle body(double s, [Color? c]) =>
        GoogleFonts.manrope(fontSize: s, color: c ?? muted);

    Widget section(String title, String? action, VoidCallback? onTap, Widget child) => Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: head(19))),
                  if (action != null)
                    InkWell(
                      onTap: onTap,
                      child: Text(
                        action,
                        style: body(12.5, accent).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        );

    final hero = ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: AspectRatio(
        aspectRatio: 0.92,
        child: GestureDetector(
          onTap: () => _open(const MemoryLaneScreen()),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_photo != null)
                _DashPhoto(src: _photo!)
              else
                Container(
                  color: dark ? const Color(0xFF1F2B34) : const Color(0xFF4B5842),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.45, 1],
                    colors: [Colors.transparent, Color(0xE60F1418)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: dark ? AppColors.peachDark : AppColors.peach,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        "TODAY'S FOCUS",
                        style: GoogleFonts.manrope(
                          fontSize: 10.5,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('Live in the Moment', style: head(28, Colors.white)),
                    const SizedBox(height: 6),
                    Text(
                      _tasks.isEmpty ? 'No tasks due today — enjoy your day' : '$done of ${_tasks.length} tasks done',
                      style: body(13, Colors.white.withValues(alpha: 0.9)),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: score,
                        minHeight: 6,
                        color: dark ? AppColors.peachDark : AppColors.terracotta,
                        backgroundColor: Colors.white24,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    Widget shortcut(String label, IconData icon, Color tint, VoidCallback onTap) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border, width: 1),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: tint.withValues(alpha: dark ? 0.22 : 0.16),
                    child: Icon(icon, size: 19, color: tint),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: body(11, text).copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        );

    final shortcuts = Row(
      children: [
        shortcut('Memories', Icons.camera_alt_outlined, dark ? AppColors.peachDark : AppColors.terracotta, () => _open(const MemoryLaneScreen())),
        const SizedBox(width: 8),
        shortcut('Journal', Icons.menu_book_outlined, dark ? AppColors.sageDark : AppColors.sage, () => widget.onNavigateTab?.call(3)),
        const SizedBox(width: 8),
        shortcut('Wellness', Icons.spa_outlined, dark ? AppColors.sageDark : AppColors.sage, () => _open(const WellnessScreen())),
        const SizedBox(width: 8),
        shortcut('Docs', Icons.folder_outlined, dark ? AppColors.peachDark : AppColors.terracotta, () => _open(const DocumentsScreen(initialTab: 0, isolated: true))),
        const SizedBox(width: 8),
        shortcut('Notes', Icons.push_pin_outlined, dark ? AppColors.sageDark : AppColors.sage, _openNotes),
      ],
    );

    final tasks = section(
      "Today's tasks",
      null,
      null,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final f in ['All', 'To do', 'Done'])
                ChoiceChip(
                  label: Text(
                    f,
                    style: body(12, _filter == f ? chipActiveFg : text).copyWith(fontWeight: FontWeight.w600),
                  ),
                  selected: _filter == f,
                  selectedColor: accent,
                  backgroundColor: accentSoft,
                  side: BorderSide.none,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _filter = f),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading)
            LinearProgressIndicator(color: accent)
          else if (shown.isEmpty)
            Text(_filter == 'All' ? 'Nothing due today.' : 'No $_filter tasks today.', style: body(13))
          else
            for (final t in shown)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _toggle(t),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        t['isCompleted'] == true ? Icons.check_circle_rounded : Icons.circle_outlined,
                        color: t['isCompleted'] == true ? (dark ? AppColors.sageDark : AppColors.sage) : accent,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (t['title'] ?? 'Task').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: body(14.5, text).copyWith(
                                fontWeight: FontWeight.w600,
                                decoration: t['isCompleted'] == true ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            if ((t['description'] ?? '').toString().isNotEmpty)
                              Text(
                                t['description'].toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: body(12),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );

    String url(JsonMap m) {
      final media = m['media'];
      return media is List && media.isNotEmpty && media.first is Map ? (media.first['url'] ?? '').toString() : '';
    }

    final memories = section(
      'Recent memories',
      'See all',
      () => _open(const MemoryLaneScreen()),
      _memories.isEmpty
          ? Text('Add memories in Memory Lane.', style: body(13))
          : Row(
              children: [
                for (final m in _memories)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(
                      width: 78,
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: SizedBox(width: 78, height: 78, child: _DashPhoto(src: url(m))),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (m['title'] ?? 'Memory').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: body(11.5, text).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );

    final notes = section(
      'Remember this',
      'Manage',
      _openNotes,
      _notes.isEmpty
          ? InkWell(onTap: _openNotes, child: Text('Pin your first note', style: body(13)))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final n in _notes)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dark ? AppColors.surfaceAltDark : AppColors.surfaceAltLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (n['title'] ?? n['label'] ?? 'Note').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: body(13.5, text).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          (n['content'] ?? n['description'] ?? n['value'] ?? '').toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: body(12.5),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );

    return Container(
      color: bg,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: RefreshIndicator(
              color: accent,
              onRefresh: _load,
              child: LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth >= 760;
                  final header = [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_name.isEmpty ? hello : '$hello, $_name', style: head(wide ? 32 : 26)),
                              const SizedBox(height: 4),
                              Text(
                                "Let's make today meaningful • ${DateFormat('EEE, d MMM').format(now)}",
                                style: body(13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ];
                  final left = [hero, const SizedBox(height: 14), shortcuts];
                  final right = [tasks, memories, notes];
                  return ListView(
                    padding: EdgeInsets.fromLTRB(wide ? 28 : 16, 18, wide ? 28 : 16, 32),
                    children: [
                      ...header,
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: Column(children: left)),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 6,
                              child: Transform.translate(
                                offset: const Offset(0, -14),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: right),
                              ),
                            ),
                          ],
                        )
                      else ...[...left, const SizedBox(height: 4), ...right],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashPhoto extends StatelessWidget {
  final String src;
  final BoxFit fit;
  const _DashPhoto({required this.src, this.fit = BoxFit.cover});

  static final Map<String, Uint8List> _bytesCache = {};

  @override
  Widget build(BuildContext context) {
    if (src.startsWith('data:image')) {
      try {
        final bytes = _bytesCache.putIfAbsent(
          src,
          () => base64Decode(src.split(',').last),
        );
        return Image.memory(
          bytes,
          fit: fit,
          alignment: Alignment.topCenter,
          gaplessPlayback: true,
        );
      } catch (_) {}
    }
    if (src.startsWith('http')) {
      return Image.network(
        src,
        fit: fit,
        alignment: Alignment.topCenter,
        gaplessPlayback: true,
      );
    }
    return Container(
      width: 60,
      height: 60,
      color: Colors.black12,
      child: const Icon(Icons.photo_outlined),
    );
  }
}
