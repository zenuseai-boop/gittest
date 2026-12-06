import 'package:flutter/material.dart';

/// Mochi palette, sampled from the design mock-ups.
class Mc {
  Mc._();
  static const Color ink = Color(0xFF1B0F5E); // names, bubble text
  static const Color muted = Color(0xFF7D6CB8); // secondary text
  static const Color accent = Color(0xFF5B2BD6); // chips / active labels
  static const Color violet = Color(0xFF8B5CF6); // outgoing bubble (start)
  static const Color periwinkle = Color(0xFF6C7DF5); // outgoing bubble (end)
  static const Color online = Color(0xFF34D27B);
  static const Color pink = Color(0xFFF43F9E);
  static const Color black = Color(0xFF050505);
  static const String font = 'Nunito';
}

/// `Color.withOpacity` without the deprecation noise.
Color alpha(Color c, double o) =>
    c.withAlpha((o.clamp(0.0, 1.0) * 255).round());

TextStyle mcText(
  double size, {
  FontWeight w = FontWeight.w700,
  Color color = Mc.ink,
  double? height,
  double? letterSpacing,
}) =>
    TextStyle(
      fontFamily: Mc.font,
      fontSize: size,
      fontWeight: w,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: Mc.font,
    colorScheme: ColorScheme.fromSeed(seedColor: Mc.violet),
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Mc.ink,
      contentTextStyle: mcText(14, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}
