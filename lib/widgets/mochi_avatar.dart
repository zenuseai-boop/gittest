import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Round avatar with the white glow ring and optional green "online" dot.
class MochiAvatar extends StatelessWidget {
  const MochiAvatar({
    super.key,
    required this.asset,
    this.size = 56,
    this.online = false,
    this.ring = true,
  });

  final String asset;
  final double size;
  final bool online;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final dot = size * 0.24;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: ring
                  ? Border.all(color: alpha(Colors.white, 0.95), width: size * 0.045)
                  : null,
              boxShadow: [
                BoxShadow(
                  color: alpha(Mc.accent, 0.22),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(asset, fit: BoxFit.cover),
            ),
          ),
          if (online)
            Positioned(
              right: -size * 0.02,
              bottom: size * 0.02,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: Mc.online,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: dot * 0.16),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
