import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../core/api_service.dart';
import '../core/app_theme.dart';

typedef JsonMap = Map<String, dynamic>;

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  int _tab = 0; // 0: Month View (Circular), 1: Entries (Recap), 2: Quick Notes
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);

  List<JsonMap> _entries = [];
  List<JsonMap> _notes = [];
  bool _loading = true;
  String? _error;

  static const _moods = ['happy', 'calm', 'grateful', 'tired', 'stressed'];
  static const _moodEmojis = {
    'happy': '😊',
    'calm': '😌',
    'grateful': '🙏',
    'tired': '😴',
    'stressed': '😵‍💫',
  };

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
        ApiService.get('/journal'),
        ApiService.get('/notes'),
      ]);
      if (mounted) {
        setState(() {
          _entries = (results[0] is List ? results[0] as List : [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _notes = (results[1] is List ? results[1] as List : [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  DateTime? _entryDate(JsonMap entry) {
    final raw = entry['date'] ?? entry['createdAt'];
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  List<JsonMap> get _monthEntries {
    final list = _entries.where((e) {
      final dt = _entryDate(e);
      return dt != null && dt.year == _visibleMonth.year && dt.month == _visibleMonth.month;
    }).toList();
    list.sort((a, b) {
      final da = _entryDate(a) ?? DateTime(1970);
      final db = _entryDate(b) ?? DateTime(1970);
      return db.compareTo(da);
    });
    return list;
  }

  Future<void> _addJournalDialog({DateTime? initialDate}) async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final picker = ImagePicker();
    String selectedMood = 'calm';
    String photoDataUrl = '';
    Uint8List? previewBytes;
    final entryDate = initialDate ?? DateTime.now();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('New Journal Entry', style: GoogleFonts.fraunces()),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('EEEE, d MMM yyyy').format(entryDate),
                    style: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.terracotta),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(hintText: 'Title (optional)'),
                  ),
                  const SizedBox(height: 12),
                  const Text('Mood:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _moods.map((m) {
                      final active = selectedMood == m;
                      return ChoiceChip(
                        label: Text('${_moodEmojis[m]} $m'),
                        selected: active,
                        onSelected: (_) => setDialogState(() => selectedMood = m),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: contentCtrl,
                    decoration: const InputDecoration(hintText: 'Write your thoughts...'),
                    maxLines: 5,
                    autofocus: true,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: Text(previewBytes == null ? 'Upload Photo' : 'Change Photo'),
                        onPressed: () async {
                          final XFile? file = await picker.pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 75,
                            maxWidth: 1280,
                          );
                          if (file == null) return;
                          final bytes = await file.readAsBytes();
                          final b64 = base64Encode(bytes);
                          final ext = file.name.toLowerCase().endsWith('.png') ? 'png' : 'jpeg';
                          setDialogState(() {
                            previewBytes = bytes;
                            photoDataUrl = 'data:image/$ext;base64,$b64';
                          });
                        },
                      ),
                      if (previewBytes != null) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => setDialogState(() {
                            previewBytes = null;
                            photoDataUrl = '';
                          }),
                          child: const Text('Remove', style: TextStyle(color: Colors.redAccent)),
                        ),
                      ],
                    ],
                  ),
                  if (previewBytes != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        previewBytes!,
                        height: 140,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );

    if (saved == true && (contentCtrl.text.trim().isNotEmpty || photoDataUrl.isNotEmpty)) {
      try {
        final created = await ApiService.post('/journal', {
          'title': titleCtrl.text.trim().isEmpty ? 'Untitled' : titleCtrl.text.trim(),
          'content': contentCtrl.text.trim(),
          'mood': selectedMood,
          'photo': photoDataUrl,
          'date': entryDate.toIso8601String(),
        });
        if (mounted && created is Map) {
          setState(() => _entries.insert(0, Map<String, dynamic>.from(created)));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save entry: $e')));
        }
      }
    }
  }

  Future<void> _deleteEntry(JsonMap entry) async {
    final id = entry['_id'].toString();
    setState(() => _entries.removeWhere((e) => e['_id'].toString() == id));
    try {
      await ApiService.delete('/journal/$id');
    } catch (_) {
      _loadData();
    }
  }

  void _openEntryModal(JsonMap entry) {
    final mood = (entry['mood'] ?? 'calm').toString();
    final emoji = _moodEmojis[mood] ?? '📝';
    final dt = _entryDate(entry);
    final dateLabel = dt != null ? DateFormat('MMM d, yyyy').format(dt).toUpperCase() : '';
    final title = (entry['title'] ?? 'Untitled').toString();
    final content = (entry['content'] ?? '').toString();
    final photo = (entry['photo'] ?? '').toString();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        contentPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (photo.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: _JournalPhoto(src: photo, width: double.infinity, height: 220),
                  ),
                  const SizedBox(height: 14),
                ],
                Text(
                  '$emoji  ${mood.toUpperCase()}  •  $dateLabel',
                  style: GoogleFonts.manrope(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: AppColors.terracotta),
                ),
                const SizedBox(height: 8),
                Text(title, textAlign: TextAlign.center, style: GoogleFonts.fraunces(fontSize: 22, fontWeight: FontWeight.w600)),
                if (content.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(content, textAlign: TextAlign.center, style: GoogleFonts.manrope(fontSize: 14, height: 1.55)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteEntry(entry);
            },
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
            label: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _addNoteDialog() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Quick Note', style: GoogleFonts.fraunces()),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'Note title'), autofocus: true),
              const SizedBox(height: 12),
              TextField(controller: contentCtrl, decoration: const InputDecoration(hintText: 'Write something quick...'), maxLines: 4),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (saved == true && (titleCtrl.text.trim().isNotEmpty || contentCtrl.text.trim().isNotEmpty)) {
      try {
        final created = await ApiService.post('/notes', {
          'title': titleCtrl.text.trim().isEmpty ? 'Note' : titleCtrl.text.trim(),
          'content': contentCtrl.text.trim(),
        });
        if (mounted && created is Map) {
          setState(() => _notes.insert(0, Map<String, dynamic>.from(created)));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save note: $e')));
        }
      }
    }
  }

  Future<void> _deleteNote(JsonMap note) async {
    final id = note['_id'].toString();
    setState(() => _notes.removeWhere((n) => n['_id'].toString() == id));
    try {
      await ApiService.delete('/notes/$id');
    } catch (_) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.charcoal : AppColors.ivory;
    final headerBg = isDark ? AppColors.surfaceAltDark : AppColors.terracotta;
    final fabBg = isDark ? AppColors.peachDark : AppColors.terracotta;
    final fabFg = isDark ? AppColors.charcoal : Colors.white;

    return Scaffold(
      backgroundColor: bg,
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: _tab == 2 ? _addNoteDialog : () => _addJournalDialog(),
        backgroundColor: fabBg,
        foregroundColor: fabFg,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            decoration: BoxDecoration(
              color: headerBg,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Text(
                    'JOURNEY',
                    style: GoogleFonts.fraunces(
                      fontSize: 22,
                      letterSpacing: 2.4,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppColors.peachDark : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      _HeaderPill(label: 'Month View', selected: _tab == 0, isDark: isDark, onTap: () => setState(() => _tab = 0)),
                      _HeaderPill(label: 'Recap', selected: _tab == 1, isDark: isDark, onTap: () => setState(() => _tab = 1)),
                      _HeaderPill(label: 'Notes', selected: _tab == 2, isDark: isDark, onTap: () => setState(() => _tab = 2)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 680;
                    return RefreshIndicator(
                      color: fabBg,
                      onRefresh: _loadData,
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 20, isWide ? 28 : 16, 96),
                        children: [
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text('Error: $_error', style: const TextStyle(color: Colors.redAccent)),
                            ),
                          if (_loading && _entries.isEmpty && _notes.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 48),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_tab == 0)
                            _buildCircularMonthView(isDark, isWide)
                          else if (_tab == 1)
                            _buildRecapGrid(isDark, isWide)
                          else
                            _buildNotesList(isDark, isWide),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircularMonthView(bool isDark, bool isWide) {
    final now = DateTime.now();
    final monthEntries = _monthEntries;
    final circleSize = isWide ? 104.0 : 88.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // < Month Year >
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: Icon(Icons.chevron_left_rounded, color: isDark ? AppColors.peachDark : AppColors.sage),
              onPressed: () => setState(() => _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1)),
            ),
            const SizedBox(width: 8),
            Text(
              DateFormat('MMMM yyyy').format(_visibleMonth),
              style: GoogleFonts.fraunces(
                fontSize: isWide ? 28 : 24,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.inkDark : AppColors.sage,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(Icons.chevron_right_rounded, color: isDark ? AppColors.peachDark : AppColors.sage),
              onPressed: () => setState(() => _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1)),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Only render circles for saved entries (no empty day circles)
        if (monthEntries.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Column(
              children: [
                Text(
                  'No entries in ${DateFormat('MMMM yyyy').format(_visibleMonth)} yet.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap + to save your first moment.',
                  style: GoogleFonts.manrope(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.peachDark : AppColors.terracotta,
                  ),
                ),
              ],
            ),
          )
        else
          Wrap(
            alignment: WrapAlignment.center,
            spacing: isWide ? 20 : 14,
            runSpacing: isWide ? 20 : 14,
            children: monthEntries.map((entry) {
              final dt = _entryDate(entry);
              final isToday = dt != null && DateUtils.isSameDay(dt, now);
              final photo = (entry['photo'] ?? '').toString();
              final mood = (entry['mood'] ?? '').toString();
              final emoji = _moodEmojis[mood] ?? '📝';
              final label = dt != null ? DateFormat('MMM d').format(dt).toUpperCase() : '';

              return GestureDetector(
                onTap: () => _openEntryModal(entry),
                child: SizedBox(
                  width: circleSize,
                  child: Column(
                    children: [
                      Container(
                        width: circleSize,
                        height: circleSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isToday
                                ? (isDark ? AppColors.peachDark : AppColors.sage)
                                : (isDark ? AppColors.borderDark : AppColors.borderLight),
                            width: isToday ? 3 : 1.5,
                          ),
                          color: isDark ? AppColors.surfaceDark : AppColors.peach,
                        ),
                        padding: EdgeInsets.all(isToday ? 3 : 0),
                        child: ClipOval(
                          child: photo.isNotEmpty
                              ? _JournalPhoto(src: photo, width: double.infinity, height: double.infinity)
                              : Center(
                                  child: Text(emoji, style: TextStyle(fontSize: isWide ? 32 : 26)),
                                ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isToday ? 'TODAY' : label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: isToday
                              ? (isDark ? AppColors.peachDark : AppColors.sage)
                              : (isDark ? AppColors.mutedInkDark : AppColors.mutedInk),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildPolaroidCard(JsonMap entry, bool isDark) {
    final photo = (entry['photo'] ?? '').toString();
    final dt = _entryDate(entry);
    final dateLabel = dt != null ? DateFormat('MMM d, yyyy').format(dt).toUpperCase() : '';
    final title = (entry['title'] ?? 'Untitled').toString();
    final content = (entry['content'] ?? '').toString();
    final mood = (entry['mood'] ?? 'calm').toString();
    final emoji = _moodEmojis[mood] ?? '📝';

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => _openEntryModal(entry),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: Column(
          children: [
            if (photo.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: _JournalPhoto(src: photo, width: double.infinity, height: 220),
              )
            else
              Container(
                height: 110,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceAltDark : AppColors.sageSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(child: Text(emoji, style: const TextStyle(fontSize: 42))),
              ),
            const SizedBox(height: 12),
            Text(
              dateLabel,
              style: GoogleFonts.manrope(
                fontSize: 12,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.peachDark : AppColors.terracotta,
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w600)),
            if (content.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                content,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.manrope(fontSize: 13.5, color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecapGrid(bool isDark, bool isWide) {
    if (_entries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: const Center(child: Text('No journal entries yet. Tap + to create your first memory.')),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recap',
          style: GoogleFonts.fraunces(fontSize: 24, fontWeight: FontWeight.w600, color: isDark ? AppColors.inkDark : AppColors.sage),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _entries.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isWide ? 4 : 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 14,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (_, idx) {
            final entry = _entries[idx];
            final photo = (entry['photo'] ?? '').toString();
            final dt = _entryDate(entry);
            final label = dt != null ? DateFormat('MMM d').format(dt).toUpperCase() : '';
            final mood = (entry['mood'] ?? 'calm').toString();
            final emoji = _moodEmojis[mood] ?? '📝';

            return InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _openEntryModal(entry),
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: isDark ? AppColors.surfaceDark : AppColors.sageSoft,
                        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: photo.isNotEmpty
                          ? _JournalPhoto(src: photo, width: double.infinity, height: double.infinity)
                          : Center(child: Text(emoji, style: const TextStyle(fontSize: 32))),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildNotesList(bool isDark, bool isWide) {
    if (_notes.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: const Center(child: Text('No quick notes yet. Tap + to jot something down.')),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _notes.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 3 : 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (_, idx) {
        final note = _notes[idx];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.peachDark : AppColors.terracotta,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      (note['title'] ?? 'Note').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fraunces(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16),
                    onPressed: () => _deleteNote(note),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Text(
                  (note['content'] ?? '').toString(),
                  overflow: TextOverflow.fade,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    height: 1.45,
                    color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _JournalPhoto extends StatelessWidget {
  final String src;
  final double width;
  final double height;
  const _JournalPhoto({required this.src, required this.width, required this.height});

  static final Map<String, Uint8List> _cache = {};

  @override
  Widget build(BuildContext context) {
    if (src.startsWith('data:image')) {
      try {
        final bytes = _cache.putIfAbsent(src, () => base64Decode(src.split(',').last));
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          gaplessPlayback: true,
        );
      } catch (_) {}
    }
    if (src.startsWith('http')) {
      return Image.network(
        src,
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        gaplessPlayback: true,
      );
    }
    return const SizedBox.shrink();
  }
}

class _HeaderPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _HeaderPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? AppColors.peachDark : Colors.white)
        : (isDark ? AppColors.surfaceDark : Colors.white.withValues(alpha: 0.22));
    final fg = selected
        ? (isDark ? AppColors.charcoal : AppColors.terracotta)
        : Colors.white;

    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}
