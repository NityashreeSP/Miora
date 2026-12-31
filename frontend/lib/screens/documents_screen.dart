import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/api_service.dart';
import '../core/notification_service.dart';
import '../core/app_theme.dart';

class DocumentsScreen extends StatefulWidget {
  final int initialTab;
  final bool isolated;
  const DocumentsScreen({super.key, this.initialTab = 0, this.isolated = false});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  late int _tab; // 0: Documents, 1: Remember This, 2: Notifications
  List<Map<String, dynamic>> _docs = [];
  List<Map<String, dynamic>> _remembers = [];
  List<Map<String, dynamic>> _notifications = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.get('/documents'),
        ApiService.get('/remember/notes'),
        ApiService.get('/notifications'),
      ]);
      if (mounted) {
        setState(() {
          _docs = results[0] is List
              ? (results[0] as List<dynamic>)
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
              : [];
          _remembers = results[1] is List
              ? (results[1] as List<dynamic>)
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
              : [];
          _notifications = results[2] is List
              ? (results[2] as List<dynamic>)
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
              : [];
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

  Future<void> _addDocDialog() async {
    final titleCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'ID / Personal');
    final urlCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Document', style: GoogleFonts.fraunces()),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'Document name'), autofocus: true),
                const SizedBox(height: 10),
                TextField(controller: catCtrl, decoration: const InputDecoration(hintText: 'Category')),
                const SizedBox(height: 10),
                TextField(controller: urlCtrl, decoration: const InputDecoration(hintText: 'File / Drive URL (optional)')),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, decoration: const InputDecoration(hintText: 'Notes / ID number (optional)'), maxLines: 2),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      try {
        final created = await ApiService.post('/documents', {
          'name': titleCtrl.text.trim(),
          'title': titleCtrl.text.trim(),
          'category': catCtrl.text.trim().isEmpty ? 'General' : catCtrl.text.trim(),
          'fileUrl': urlCtrl.text.trim(),
          'notes': notesCtrl.text.trim(),
        });
        if (mounted && created is Map) {
          setState(() => _docs.insert(0, Map<String, dynamic>.from(created)));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save document: $e')),
          );
        }
      }
    }
  }

  Future<void> _addRememberDialog() async {
    final keyCtrl = TextEditingController();
    final valCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'General');
    DateTime? remindAt;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Remember This', style: GoogleFonts.fraunces()),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: keyCtrl,
                    decoration: const InputDecoration(hintText: 'What is it? (e.g. Google Meet)'),
                    autofocus: true,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: valCtrl,
                    decoration: const InputDecoration(hintText: 'Detail / value (e.g. Starts at 4:30 PM)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: catCtrl,
                    decoration: const InputDecoration(hintText: 'Category'),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.alarm_add_rounded, size: 18),
                    label: Text(
                      remindAt == null
                          ? 'Set Reminder Alarm (Optional)'
                          : DateFormat('EEE, d MMM • h:mm a').format(remindAt!),
                      style: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () async {
                      final now = DateTime.now();
                      final date = await showDatePicker(
                        context: ctx,
                        initialDate: remindAt ?? now,
                        firstDate: now,
                        lastDate: DateTime(now.year + 5),
                      );
                      if (date == null || !ctx.mounted) return;
                      final time = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(
                          remindAt ?? now.add(const Duration(minutes: 10)),
                        ),
                      );
                      if (time == null) return;
                      setDialogState(() {
                        remindAt = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        );
                      });
                    },
                  ),
                  if (remindAt != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => setDialogState(() => remindAt = null),
                        child: const Text('Clear alarm'),
                      ),
                    ),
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

    if (saved == true && keyCtrl.text.trim().isNotEmpty && valCtrl.text.trim().isNotEmpty) {
      try {
        final payload = <String, dynamic>{
          'title': keyCtrl.text.trim(),
          'content': valCtrl.text.trim(),
          'category': catCtrl.text.trim().isEmpty ? 'General' : catCtrl.text.trim(),
          if (remindAt != null) 'remindAt': remindAt!.toIso8601String(),
        };
        final created = await ApiService.post('/remember/notes', payload);

        if (remindAt != null) {
          final rawId = (created is Map ? created['_id']?.toString() : null) ??
              DateTime.now().millisecondsSinceEpoch.toString();
          final notifId = rawId.hashCode & 0x7FFFFFFF;
          await NotificationService.scheduleReminder(
            id: notifId,
            title: 'Remember: ${keyCtrl.text.trim()}',
            body: valCtrl.text.trim(),
            remindAt: remindAt!,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Alarm set for ${DateFormat('d MMM, h:mm a').format(remindAt!)}',
                ),
              ),
            );
          }
        }

        if (mounted && created is Map) {
          final item = Map<String, dynamic>.from(created);
          if (remindAt != null && item['remindAt'] == null) {
            item['remindAt'] = remindAt!.toIso8601String();
          }
          setState(() => _remembers.insert(0, item));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save item: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteDoc(Map<String, dynamic> doc) async {
    final id = doc['_id'].toString();
    setState(() => _docs.removeWhere((d) => d['_id'].toString() == id));
    try {
      await ApiService.delete('/documents/$id');
    } catch (_) {
      _loadData();
    }
  }

  Future<void> _deleteRemember(Map<String, dynamic> item) async {
    final id = item['_id'].toString();
    setState(() => _remembers.removeWhere((r) => r['_id'].toString() == id));
    try {
      await NotificationService.cancel(id.hashCode & 0x7FFFFFFF);
      await ApiService.delete('/remember/notes/$id');
    } catch (_) {
      _loadData();
    }
  }

  void _viewDocument(Map<String, dynamic> doc) {
    final name = (doc['name'] ?? doc['title'] ?? 'Document').toString();
    final category = (doc['category'] ?? 'General').toString();
    final notes = (doc['notes'] ?? '').toString();
    final fileData = (doc['file'] ?? doc['fileUrl'] ?? doc['url'] ?? '').toString();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name, style: GoogleFonts.fraunces()),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Category: $category', style: GoogleFonts.manrope(fontWeight: FontWeight.w600)),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(notes, style: GoogleFonts.manrope()),
                ],
                if (fileData.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SelectableText(fileData, style: GoogleFonts.manrope(fontSize: 12)),
                ] else ...[
                  const SizedBox(height: 12),
                  Text(
                    'No file attachment stored for this record.',
                    style: GoogleFonts.manrope(color: Colors.grey),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.charcoal : AppColors.ivory;
    final accent = isDark ? AppColors.peachDark : AppColors.sage;
    final fabFg = isDark ? AppColors.charcoal : Colors.white;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        title: Text('Vault & Alerts', style: GoogleFonts.fraunces(fontWeight: FontWeight.w600)),
      ),
      floatingActionButton: _tab == 2
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              onPressed: _tab == 0 ? _addDocDialog : _addRememberDialog,
              backgroundColor: accent,
              foregroundColor: fabFg,
              icon: const Icon(Icons.add_rounded),
              label: Text(_tab == 0 ? 'Add Doc' : 'Remember'),
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 680;
                return RefreshIndicator(
                  color: accent,
                  onRefresh: _loadData,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 10, isWide ? 28 : 16, 96),
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _TabPill(label: 'Documents', selected: _tab == 0, isDark: isDark, onTap: () => setState(() => _tab = 0)),
                          _TabPill(label: 'Remember This', selected: _tab == 1, isDark: isDark, onTap: () => setState(() => _tab = 1)),
                          _TabPill(label: 'Notifications', selected: _tab == 2, isDark: isDark, onTap: () => setState(() => _tab = 2)),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text('Error: $_error', style: const TextStyle(color: Colors.redAccent)),
                        ),
                      if (_loading && _docs.isEmpty && _remembers.isEmpty && _notifications.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Center(child: CircularProgressIndicator(color: accent)),
                        )
                      else if (_tab == 0)
                        _buildDocs(isDark, isWide)
                      else if (_tab == 1)
                        _buildRemembers(isDark, isWide)
                      else
                        _buildNotifications(isDark),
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

  Widget _buildDocs(bool isDark, bool isWide) {
    if (_docs.isEmpty) {
      return _CleanCard(
        isDark: isDark,
        child: const Padding(
          padding: EdgeInsets.all(28),
          child: Center(child: Text('No documents saved yet. Tap "Add Doc" to store important records.')),
        ),
      );
    }

    final iconTint = isDark ? AppColors.peachDark : AppColors.terracotta;
    final items = _docs.map((doc) {
      final name = (doc['name'] ?? doc['title'] ?? 'Document').toString();
      final cat = (doc['category'] ?? 'General').toString();
      final notes = (doc['notes'] ?? '').toString();
      return _CleanCard(
        isDark: isDark,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _viewDocument(doc),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: iconTint.withValues(alpha: isDark ? 0.2 : 0.14),
                  child: Icon(Icons.description_outlined, color: iconTint, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notes.isNotEmpty ? '$cat • $notes' : cat,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                          fontSize: 12.5,
                          color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded, size: 19, color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk),
                  onPressed: () => _deleteDoc(doc),
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();

    if (isWide) {
      return GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 82,
        children: items,
      );
    }

    return Column(
      children: items
          .map((w) => Padding(padding: const EdgeInsets.only(bottom: 10), child: w))
          .toList(),
    );
  }

  Widget _buildRemembers(bool isDark, bool isWide) {
    if (_remembers.isEmpty) {
      return _CleanCard(
        isDark: isDark,
        child: const Padding(
          padding: EdgeInsets.all(28),
          child: Center(child: Text('Nothing pinned yet. Save codes, locations, or quick facts here.')),
        ),
      );
    }

    final iconTint = isDark ? AppColors.sageDark : AppColors.sage;
    final items = _remembers.map((item) {
      final rawRemind = item['remindAt']?.toString();
      final remindDate = rawRemind != null ? DateTime.tryParse(rawRemind)?.toLocal() : null;
      return _CleanCard(
        isDark: isDark,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: iconTint.withValues(alpha: isDark ? 0.2 : 0.14),
                child: Icon(Icons.push_pin_outlined, color: iconTint, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (item['title'] ?? 'Fact').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (item['content'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        fontSize: 12.5,
                        color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                      ),
                    ),
                    if (remindDate != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Icon(Icons.alarm_rounded, size: 14, color: isDark ? AppColors.peachDark : AppColors.terracotta),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                DateFormat('EEE, d MMM • h:mm a').format(remindDate),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? AppColors.peachDark : AppColors.terracotta,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline_rounded, size: 19, color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk),
                onPressed: () => _deleteRemember(item),
              ),
            ],
          ),
        ),
      );
    }).toList();

    return Column(
      children: items
          .map((w) => Padding(padding: const EdgeInsets.only(bottom: 10), child: w))
          .toList(),
    );
  }

  Widget _buildNotifications(bool isDark) {
    if (_notifications.isEmpty) {
      return _CleanCard(
        isDark: isDark,
        child: const Padding(
          padding: EdgeInsets.all(28),
          child: Center(child: Text('You are all caught up! No notifications right now.')),
        ),
      );
    }

    return Column(
      children: _notifications.map((n) {
        final dateRaw = n['createdAt'] ?? n['date'];
        final dateLabel = dateRaw != null
            ? DateFormat('d MMM, h:mm a').format(DateTime.tryParse(dateRaw.toString())?.toLocal() ?? DateTime.now())
            : '';
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _CleanCard(
            isDark: isDark,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: (isDark ? AppColors.peachDark : AppColors.peach).withValues(alpha: isDark ? 0.2 : 0.7),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      size: 19,
                      color: isDark ? AppColors.peachDark : AppColors.terracotta,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (n['title'] ?? 'Alert').toString(),
                          style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          (n['message'] ?? '').toString(),
                          style: GoogleFonts.manrope(
                            fontSize: 12.5,
                            color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                          ),
                        ),
                        if (dateLabel.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            dateLabel,
                            style: GoogleFonts.manrope(
                              fontSize: 11.5,
                              color: isDark ? AppColors.sageDark : AppColors.sage,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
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
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? Colors.transparent : (isDark ? AppColors.borderDark : AppColors.borderLight),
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
