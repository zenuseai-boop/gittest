import 'package:flutter/material.dart';

enum MochiBg { intro, chat, gradient }

/// Full-screen wallpaper (from Background.zip) with an optional child.
class MochiBackground extends StatelessWidget {
  const MochiBackground({super.key, required this.kind, this.child});

  final MochiBg kind;
  final Widget? child;

  static String assetFor(MochiBg kind) {
    switch (kind) {
      case MochiBg.intro:
        return 'assets/backgrounds/intro_bg.png';
      case MochiBg.chat:
        return 'assets/backgrounds/chat_bg.png';
      case MochiBg.gradient:
        return 'assets/backgrounds/gradient_bg.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          assetFor(kind),
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
        ),
        if (child != null) child!,
      ],
    );
  }
}
