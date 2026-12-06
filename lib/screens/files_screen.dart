import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/mochi_background.dart';
import '../widgets/glass_box.dart';
import 'media_screen.dart';

/// Placeholder "Files" tab (file sharing is not part of this build).
class FilesScreen extends StatelessWidget {
  const FilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MochiBackground(
        kind: MochiBg.gradient,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const MediaHeader(title: 'Files', icon: Icons.folder_open_rounded),
              Expanded(
                child: Center(
                  child: GlassBox(
                    radius: 24,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.folder_open_rounded,
                            size: 44, color: Mc.accent),
                        const SizedBox(height: 8),
                        Text('No files yet',
                            style: mcText(18, w: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('Shared files will appear here.',
                            style: mcText(14,
                                w: FontWeight.w600, color: Mc.muted)),
                      ],
                    ),
                  ),
                ),
              ),
              const MediaNavBar(index: 3),
            ],
          ),
        ),
      ),
    );
  }
}
