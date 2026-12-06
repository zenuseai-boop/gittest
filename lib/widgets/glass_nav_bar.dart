import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'glass_box.dart';

class NavItemData {
  const NavItemData(this.icon, this.activeIcon, this.label);
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Floating glass bottom navigation (4 or 5 items, active one glows).
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });

  final List<NavItemData> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(8, 0, 8, bottom > 0 ? bottom * 0.45 : 8),
      child: GlassBox(
        radius: 36,
        height: 70,
        blur: 14,
        opacity: 0.5,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavButton(
                  data: items[i],
                  active: i == index,
                  onTap: () => onTap(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.data,
    required this.active,
    required this.onTap,
  });

  final NavItemData data;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? Mc.accent : Mc.muted;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 62,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: active
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      alpha(Colors.white, 0.85),
                      alpha(const Color(0xFFD9C8FF), 0.7),
                    ],
                  )
                : null,
            boxShadow: active
                ? [
                    BoxShadow(
                      color: alpha(Mc.violet, 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(active ? data.activeIcon : data.icon, size: 26, color: color),
              const SizedBox(height: 2),
              Text(
                data.label,
                maxLines: 1,
                style: mcText(11.2, w: FontWeight.w800, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
