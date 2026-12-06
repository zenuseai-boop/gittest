import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Frosted "glass" surface used by chips, bars, keys and bubbles.
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    this.child,
    this.radius = 20,
    this.padding,
    this.opacity = 0.5,
    this.blur = 0,
    this.width,
    this.height,
    this.borderOpacity = 0.75,
    this.glow = true,
    this.tint,
    this.gradient,
    this.borderColor,
  });

  final Widget? child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double opacity;
  final double blur;
  final double? width;
  final double? height;
  final double borderOpacity;
  final bool glow;
  final Color? tint;
  final Gradient? gradient;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: gradient ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                alpha(Colors.white, opacity + 0.15),
                alpha(tint ?? Colors.white, opacity * 0.7),
              ],
            ),
        border: Border.all(
          color: borderColor ?? alpha(Colors.white, borderOpacity),
          width: 1.2,
        ),
      ),
      child: child,
    );
    if (blur > 0) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: surface,
      );
    }
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: glow
            ? [
                BoxShadow(
                  color: alpha(Mc.accent, 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: ClipRRect(borderRadius: r, child: surface),
    );
  }
}

/// Round glass icon button (header "+" / "...", search, call, ...).
class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 36,
    this.iconSize = 20,
    this.color = Colors.white,
    this.opacity = 0.28,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: alpha(Colors.white, opacity),
          border: Border.all(color: alpha(Colors.white, 0.45), width: 1),
        ),
        child: Icon(icon, size: iconSize, color: color),
      ),
    );
  }
}
