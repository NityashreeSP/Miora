import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/api_service.dart';
import '../core/app_theme.dart';

typedef JsonMap = Map<String, dynamic>;

class MemoryLaneScreen extends StatefulWidget {
  const MemoryLaneScreen({super.key});

  @override
  State<MemoryLaneScreen> createState() => _MemoryLaneScreenState();
}

class _MemoryLaneScreenState extends State<MemoryLaneScreen> {
  List<JsonMap> _memories = [];
  String _selectedGroup = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMemories();
  }

  Future<void> _loadMemories() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.get('/memories');
      if (mounted) {
        setState(() {
          _memories = data is List
              ? (data as List<dynamic>).map((e) => JsonMap.from(e as Map)).toList()
              : <JsonMap>[];
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> get _groups {
    final set = <String>{'All', 'Dashboard'};
    for (final m in _memories) {
      final col = (m['collectionName'] ?? '').toString().trim();
      if (col.isNotEmpty) set.add(col);
    }
    return set.toList();
  }

  List<JsonMap> get _filtered {
    if (_selectedGroup == 'All') return _memories;
    return _memories
        .where((m) => (m['collectionName'] ?? 'Everyday').toString().toLowerCase() == _selectedGroup.toLowerCase())
        .toList();
  }

  List<String> _urlsOf(JsonMap m) {
    final media = m['media'] is List ? (m['media'] as List<dynamic>) : [];
    return media
        .whereType<Map>()
        .map((e) => (e['url'] ?? '').toString())
        .where((u) => u.isNotEmpty)
        .toList();
  }

  Future<void> _moveToDashboard(JsonMap m) async {
    final id = m['_id'].toString();
    setState(() => m['collectionName'] = 'Dashboard');
    try {
      await ApiService.put('/memories/$id', {'collectionName': 'Dashboard'});
      await _loadMemories();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      _loadMemories();
    }
  }

  Future<void> _deleteMemory(String id) async {
    setState(() => _memories.removeWhere((m) => m['_id'].toString() == id));
    try {
      await ApiService.delete('/memories/$id');
    } catch (_) {
      _loadMemories();
    }
  }

  Future<void> _openViewer(JsonMap m) async {
    final urls = _urlsOf(m);
    if (urls.isEmpty) return;
    int page = 0;
    final ctrl = PageController();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 440,
            height: 500,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          (m['title'] ?? 'Memory').toString(),
                          style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (urls.length > 1)
                        Text(
                          '${page + 1}/${urls.length}',
                          style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.mutedInk),
                        ),
                      IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: ctrl,
                    itemCount: urls.length,
                    onPageChanged: (i) => setS(() => page = i),
                    itemBuilder: (_, i) => _MemPhoto(src: urls[i], fit: BoxFit.contain),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _postDialog({JsonMap? existing}) async {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: (existing?['title'] ?? '').toString());
    final groupCtrl = TextEditingController(text: (existing?['collectionName'] ?? 'Dashboard').toString());
    final media = <JsonMap>[];
    if (existing != null && existing['media'] is List) {
      for (final item in (existing['media'] as List<dynamic>)) {
        if (item is Map) media.add(JsonMap.from(item));
      }
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(isEdit ? 'Edit Memory' : 'New Memory', style: GoogleFonts.fraunces()),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                  const SizedBox(height: 10),
                  TextField(controller: groupCtrl, decoration: const InputDecoration(labelText: 'Group / Album')),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _groups
                        .where((g) => g != 'All')
                        .map((g) => ActionChip(label: Text(g), onPressed: () => setS(() => groupCtrl.text = g)))
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(media.isEmpty ? 'Upload Photos' : 'Add More (${media.length})'),
                    onPressed: () async {
                      final res = await FilePicker.pickFiles(type: FileType.image, allowMultiple: true, withData: true);
                      if (res != null) {
                        for (final f in res.files) {
                          if (f.bytes == null) continue;
                          final ext = (f.extension ?? 'jpg').toLowerCase();
                          final mime = ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg';
                          media.add({'url': 'data:$mime;base64,${base64Encode(f.bytes!)}', 'type': 'image', 'caption': ''});
                        }
                        setS(() {});
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(isEdit ? 'Update' : 'Post')),
          ],
        ),
      ),
    );

    if (saved == true) {
      final payload = {
        'title': titleCtrl.text.trim().isEmpty ? 'Memory' : titleCtrl.text.trim(),
        'collectionName': groupCtrl.text.trim().isEmpty ? 'Dashboard' : groupCtrl.text.trim(),
        'media': media,
      };
      if (isEdit) {
        await ApiService.put('/memories/${existing['_id']}', payload);
      } else {
        await ApiService.post('/memories', payload);
      }
      await _loadMemories();
    }
  }

  Widget _buildMemoryCard(JsonMap m, bool isDark, {required double height, bool isHero = false}) {
    final urls = _urlsOf(m);
    final group = (m['collectionName'] ?? 'Everyday').toString();
    final title = (m['title'] ?? 'Memory').toString();
    final isPinned = group.toLowerCase() == 'dashboard';
    final dateStr = DateFormat('MMM d').format(
      DateTime.tryParse((m['date'] ?? m['createdAt'] ?? '').toString())?.toLocal() ?? DateTime.now(),
    ).toUpperCase();

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => _openViewer(m),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceAltLight,
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (urls.isNotEmpty)
              _MemPhoto(src: urls.first, fit: BoxFit.cover)
            else
              Center(
                child: Icon(
                  Icons.photo_outlined,
                  size: 36,
                  color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                ),
              ),

            // Subtle dark bottom gradient for crisp white caption legibility
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: isHero ? 110 : 88,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
            ),

            // Top-left photo count badge
            if (urls.length > 1)
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '1/${urls.length}',
                    style: GoogleFonts.manrope(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),

            // Top-right actions menu
            Positioned(
              top: 4,
              right: 4,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.black.withValues(alpha: 0.45),
                  child: const Icon(Icons.more_horiz_rounded, size: 16, color: Colors.white),
                ),
                onSelected: (v) {
                  if (v == 'dashboard') _moveToDashboard(m);
                  if (v == 'edit') _postDialog(existing: m);
                  if (v == 'delete') _deleteMemory(m['_id'].toString());
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'dashboard', child: Text('Pin to Dashboard')),
                  PopupMenuItem(value: 'edit', child: Text('Edit / Add Photos')),
                  PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.redAccent))),
                ],
              ),
            ),

            // Bottom-left caption & date
            Positioned(
              left: 14,
              right: 44,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: isHero ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.fraunces(
                      fontSize: isHero ? 21 : 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$dateStr • $group',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom-right pin badge (matches Moleskine reference)
            Positioned(
              right: 10,
              bottom: 10,
              child: InkWell(
                onTap: () => _moveToDashboard(m),
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: isPinned
                      ? (isDark ? AppColors.peachDark : AppColors.terracotta)
                      : Colors.white.withValues(alpha: 0.25),
                  child: Icon(
                    isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                    size: 14,
                    color: isPinned && isDark ? AppColors.charcoal : Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.charcoal : AppColors.ivory;
    final fabBg = isDark ? AppColors.peachDark : AppColors.sage;
    final fabFg = isDark ? AppColors.charcoal : Colors.white;
    final posts = _filtered;
    final todayLabel = DateFormat('EEEE d MMMM').format(DateTime.now()).toUpperCase();

    return Scaffold(
      backgroundColor: bg,
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: () => _postDialog(),
        backgroundColor: fabBg,
        foregroundColor: fabFg,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 680;
                return RefreshIndicator(
                  color: fabBg,
                  onRefresh: _loadMemories,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 18, isWide ? 28 : 16, 96),
                    children: [
                      // Editorial Header matching Moleskine "MEMORIES" reference
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MEMORIES',
                                  style: GoogleFonts.manrope(
                                    fontSize: isWide ? 28 : 24,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.6,
                                    color: isDark ? AppColors.inkDark : AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  todayLabel,
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.2,
                                    color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _postDialog(),
                            icon: Icon(
                              Icons.add_photo_alternate_outlined,
                              color: isDark ? AppColors.peachDark : AppColors.sage,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Minimal Filter Pills
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _groups.map((g) {
                            final active = g == _selectedGroup;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(99),
                                onTap: () => setState(() => _selectedGroup = g),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? (isDark ? AppColors.peachDark : AppColors.sage)
                                        : (isDark ? AppColors.surfaceDark : AppColors.surfaceAltLight),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: active ? Colors.transparent : (isDark ? AppColors.borderDark : AppColors.borderLight),
                                    ),
                                  ),
                                  child: Text(
                                    g,
                                    style: GoogleFonts.manrope(
                                      fontSize: 12.5,
                                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                                      color: active
                                          ? (isDark ? AppColors.charcoal : Colors.white)
                                          : (isDark ? AppColors.mutedInkDark : AppColors.mutedInk),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 18),

                      if (_loading && _memories.isEmpty)
                        const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
                      else if (posts.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                          ),
                          child: Center(
                            child: Text(
                              'No memories in "$_selectedGroup" yet. Tap + to add your first photo.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.manrope(color: isDark ? AppColors.mutedInkDark : AppColors.mutedInk),
                            ),
                          ),
                        )
                      else ...[
                        // Hero full-width card (matches top photo card in Moleskine reference)
                        _buildMemoryCard(posts.first, isDark, height: isWide ? 290 : 220, isHero: true),

                        if (posts.length > 1) ...[
                          const SizedBox(height: 12),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: posts.length - 1,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: isWide ? 3 : 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: isWide ? 0.92 : 0.82,
                            ),
                            itemBuilder: (_, idx) => _buildMemoryCard(posts[idx + 1], isDark, height: 220),
                          ),
                        ],
                      ],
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
}

class _MemPhoto extends StatelessWidget {
  final String src;
  final BoxFit fit;
  const _MemPhoto({required this.src, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    if (src.startsWith('data:image')) {
      try {
        return Image.memory(
          base64Decode(src.split(',').last),
          width: double.infinity,
          height: double.infinity,
          fit: fit,
          alignment: Alignment.topCenter,
        );
      } catch (_) {}
    }
    if (src.startsWith('http')) {
      return Image.network(
        src,
        width: double.infinity,
        height: double.infinity,
        fit: fit,
        alignment: Alignment.topCenter,
      );
    }
    return Container(color: Colors.black12, child: const Icon(Icons.broken_image_outlined));
  }
}
