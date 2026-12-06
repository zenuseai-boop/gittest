import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_services.dart';
import '../widgets/glass_box.dart';
import '../widgets/glass_nav_bar.dart';
import '../widgets/mochi_background.dart';
import 'files_screen.dart';
import 'home_shell.dart';

const List<MediaItem> _demoMedia = [
  MediaItem('assets/media/m1.jpg', MediaKind.photo, '2.4 MB'),
  MediaItem('assets/media/m2.jpg', MediaKind.photo, '1.1 MB'),
  MediaItem('assets/media/m3.jpg', MediaKind.video, '0:12'),
  MediaItem('assets/media/m4.jpg', MediaKind.photo, '3.8 MB'),
  MediaItem('assets/media/m5.jpg', MediaKind.video, '0:08'),
  MediaItem('assets/avatars/mochi_friend.png', MediaKind.photo, '1.6 MB'),
  MediaItem('assets/media/m6.jpg', MediaKind.photo, '2.1 MB'),
  MediaItem('assets/media/m9.jpg', MediaKind.video, '0:15'),
  MediaItem('assets/media/m7.jpg', MediaKind.photo, '512 KB'),
  MediaItem('assets/media/m8.jpg', MediaKind.video, '0:21'),
  MediaItem('assets/media/m3.jpg', MediaKind.photo, '1.9 MB'),
  MediaItem('assets/media/m1.jpg', MediaKind.video, '0:05'),
];

const List<NavItemData> mediaNavItems = [
  NavItemData(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Chats'),
  NavItemData(Icons.people_outline_rounded, Icons.people_alt_rounded, 'Contacts'),
  NavItemData(Icons.image_outlined, Icons.image_rounded, 'Media'),
  NavItemData(Icons.folder_open_rounded, Icons.folder_rounded, 'Files'),
  NavItemData(Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
];

/// Bottom bar used by Media / Files (design #5).
class MediaNavBar extends StatelessWidget {
  const MediaNavBar({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    return GlassNavBar(
      items: mediaNavItems,
      index: index,
      onTap: (i) {
        if (i == index) return;
        final nav = Navigator.of(context);
        switch (i) {
          case 0:
          case 1:
          case 4:
            homeTab.value = i == 4 ? 3 : i;
            nav.popUntil((r) => r.isFirst);
          case 2:
            nav.pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const MediaScreen()));
          case 3:
            nav.pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const FilesScreen()));
        }
      },
    );
  }
}

class MediaHeader extends StatelessWidget {
  const MediaHeader({super.key, required this.title, required this.icon, this.trailing = true});
  final String title;
  final IconData icon;
  final bool trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 14, 10),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded,
                color: Colors.white, size: 28),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5AA8FF), Color(0xFF7B5CF5)],
              ),
              border: Border.all(color: alpha(Colors.white, 0.6)),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title,
                style: mcText(21, w: FontWeight.w800, color: Colors.white)),
          ),
          if (trailing) ...[
            GlassCircleButton(icon: Icons.search_rounded, size: 40, iconSize: 22, onTap: () {}),
            const SizedBox(width: 10),
            GlassCircleButton(icon: Icons.grid_view_rounded, size: 40, iconSize: 22, onTap: () {}),
          ],
        ],
      ),
    );
  }
}

/// Shared Media gallery (design #5).
class MediaScreen extends StatefulWidget {
  const MediaScreen({super.key});

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  int _filter = 0; // all, photos, videos, files

  static const _rowHeights = [142.0, 134.0, 149.0];

  List<MediaItem> _items(bool demo) {
    if (!demo) return const [];
    switch (_filter) {
      case 1:
        return _demoMedia.where((e) => e.kind == MediaKind.photo).toList();
      case 2:
        return _demoMedia.where((e) => e.kind == MediaKind.video).toList();
      case 3:
        return const [];
      default:
        return _demoMedia;
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = context.read<AppServices>().repo.isDemo;
    final items = _items(demo);
    final rows = <List<MediaItem>>[];
    for (var i = 0; i < items.length; i += 3) {
      rows.add(items.sublist(i, i + 3 > items.length ? items.length : i + 3));
    }
    return Scaffold(
      body: MochiBackground(
        kind: MochiBg.gradient,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const MediaHeader(title: 'Shared Media', icon: Icons.image_rounded),
              _filters(),
              const SizedBox(height: 10),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Text('No shared media yet',
                            style: mcText(16, w: FontWeight.w700, color: Mc.muted)))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(6, 0, 6, 100),
                        itemCount: rows.length,
                        itemBuilder: (_, r) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: SizedBox(
                            height: _rowHeights[r % _rowHeights.length],
                            child: Row(
                              children: [
                                for (var k = 0; k < 3; k++) ...[
                                  if (k > 0) const SizedBox(width: 6),
                                  Expanded(
                                    child: k < rows[r].length
                                        ? _Tile(item: rows[r][k])
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
              const MediaNavBar(index: 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filters() {
    const labels = ['All', 'Photos', 'Videos', 'Files'];
    const icons = [
      Icons.image_rounded,
      Icons.photo_outlined,
      Icons.play_circle_outline_rounded,
      Icons.description_outlined,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: GlassBox(
        radius: 26,
        opacity: 0.3,
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _filter = i),
                  child: GlassBox(
                    radius: 18,
                    height: 36,
                    opacity: i == _filter ? 0.8 : 0.28,
                    glow: i == _filter,
                    borderColor: i == _filter
                        ? const Color(0xFF8FB8FF)
                        : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icons[i], size: 17, color: Mc.accent),
                        const SizedBox(width: 4),
                        Text(labels[i],
                            style: mcText(13.5,
                                w: FontWeight.w800, color: Mc.accent)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.item});
  final MediaItem item;

  @override
  Widget build(BuildContext context) {
    final video = item.kind == MediaKind.video;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          item.kind == MediaKind.file
              ? Container(
                  color: alpha(Colors.white, 0.4),
                  child: const Icon(Icons.description_outlined,
                      color: Mc.accent, size: 36))
              : Image.asset(item.asset, fit: BoxFit.cover),
          Positioned(
            top: 7,
            right: 7,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: alpha(const Color(0xFF1B0F5E), 0.55),
                borderRadius: BorderRadius.circular(video ? 14 : 9),
              ),
              child: Icon(
                video ? Icons.play_arrow_rounded : Icons.image_outlined,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          Positioned(
            left: 7,
            bottom: 7,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: alpha(const Color(0xFF1B0F5E), 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(item.label,
                  style: mcText(12, w: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
