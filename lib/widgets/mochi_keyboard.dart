import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import 'glass_box.dart';
import 'sparkle.dart';

enum _Layer { letters, symbols, emoji }

const List<String> _emoji = [
  '😀', '😁', '😂', '🤣', '😊', '😍', '😘', '😜',
  '🤗', '🥰', '😎', '🥺', '😢', '😭', '😡', '😴',
  '👍', '👋', '🙏', '👏', '💪', '🙌', '✌️', '🤝',
  '💜', '💕', '💖', '❤️', '💙', '💚', '💛', '🧡',
  '✨', '🌙', '⭐', '🔥', '🌸', '🍑', '🍓', '🍡',
  '🎉', '🎶', '☀️', '🌈', '☕', '🍜', '🍚', '🥭',
];

/// In-app glass keyboard that mirrors the mock-up (QWERTY, ?123, emoji,
/// toolbar with sticker / GIF / clipboard / settings / mic).
///
/// It edits text through callbacks so it works with any TextField. Switch to
/// the system keyboard (needed for Burmese typing) from the gear button or
/// Settings.
class MochiKeyboard extends StatefulWidget {
  const MochiKeyboard({
    super.key,
    required this.onText,
    required this.onBackspace,
    required this.onEnter,
    required this.onPaste,
    required this.onSettings,
    required this.onNotice,
  });

  final ValueChanged<String> onText;
  final VoidCallback onBackspace;
  final VoidCallback onEnter;
  final VoidCallback onPaste;
  final VoidCallback onSettings;
  final ValueChanged<String> onNotice;

  @override
  State<MochiKeyboard> createState() => _MochiKeyboardState();
}

class _MochiKeyboardState extends State<MochiKeyboard> {
  _Layer _layer = _Layer.letters;
  int _shift = 0; // 0 off, 1 once, 2 caps lock
  Timer? _repeat;

  static const double _keyH = 40;
  static const double _rowGap = 10;
  static const double _gap = 3;
  static const Color _ink = Color(0xFF3A1D8F);

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  void _type(String s) {
    HapticFeedback.selectionClick();
    final out = _layer == _Layer.letters && _shift > 0 ? s.toUpperCase() : s;
    widget.onText(out);
    if (_shift == 1) setState(() => _shift = 0);
  }

  void _startRepeat() {
    widget.onBackspace();
    _repeat?.cancel();
    _repeat = Timer.periodic(
        const Duration(milliseconds: 70), (_) => widget.onBackspace());
  }

  void _stopRepeat() {
    _repeat?.cancel();
    _repeat = null;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final bottomPad = math.max(bottomInset, 14.0) + 20;
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(child: _background()),
          ..._decorations(),
          Padding(
            padding: EdgeInsets.fromLTRB(8, 10, 8, bottomPad),
            child: LayoutBuilder(
              builder: (context, c) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _toolbar(),
                  const SizedBox(height: _rowGap),
                  switch (_layer) {
                    _Layer.letters => _letters(c.maxWidth),
                    _Layer.symbols => _symbols(c.maxWidth),
                    _Layer.emoji => _emojiPanel(c.maxWidth),
                  },
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _background() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: -150,
          child: Image.asset('assets/backgrounds/chat_bg.png',
              fit: BoxFit.fitWidth),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                alpha(const Color(0xFF8D58F4), 0.92),
                alpha(const Color(0xFFA784F8), 0.78),
                alpha(const Color(0xFFC4B2FB), 0.45),
                alpha(const Color(0xFFE6DDFE), 0.10),
              ],
              stops: const [0, 0.35, 0.7, 1],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _decorations() {
    return [
      const Align(
        alignment: Alignment(-0.52, -0.92),
        child: Sparkle(size: 14, color: Color(0xFFFFC7F2)),
      ),
      const Align(
        alignment: Alignment(-0.84, -0.62),
        child: Sparkle(size: 11, color: Color(0xFFC6E6FF)),
      ),
      const Align(
        alignment: Alignment(0.3, -0.93),
        child: Sparkle(size: 10, color: Color(0xFFEDE4FF)),
      ),
      const Align(
        alignment: Alignment(-0.97, 0.55),
        child: Sparkle(size: 10, color: Colors.white),
      ),
      const Align(
        alignment: Alignment(0.96, 0.5),
        child: Sparkle(size: 14, color: Colors.white),
      ),
      Align(
        alignment: const Alignment(-0.7, 0.96),
        child: Transform.rotate(
          angle: -0.5,
          child: Container(
            width: 6,
            height: 16,
            decoration: BoxDecoration(
              color: alpha(const Color(0xFFB892FF), 0.8),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
      Align(
        alignment: const Alignment(0.72, 0.96),
        child: Transform.rotate(
          angle: 0.5,
          child: Container(
            width: 6,
            height: 16,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD866),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------- toolbar

  Widget _toolbar() {
    Widget icon(IconData i, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 44,
            height: 38,
            child: Icon(i, size: 25, color: _ink),
          ),
        );
    return SizedBox(
      height: 38,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => setState(() => _layer =
                _layer == _Layer.emoji ? _Layer.letters : _Layer.emoji),
            child: GlassBox(
              radius: 14,
              width: 46,
              height: 34,
              opacity: 0.4,
              glow: false,
              child: const Icon(Icons.apps_rounded, size: 24, color: _ink),
            ),
          ),
          icon(Icons.sticky_note_2_outlined,
              () => setState(() => _layer = _Layer.emoji)),
          GestureDetector(
            onTap: () => widget.onNotice('GIF search is coming soon'),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 44,
              height: 38,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                  decoration: BoxDecoration(
                    border: Border.all(color: _ink, width: 2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('GIF',
                      style: mcText(11, w: FontWeight.w900, color: _ink)),
                ),
              ),
            ),
          ),
          icon(Icons.assignment_outlined, widget.onPaste),
          icon(Icons.settings_outlined, widget.onSettings),
          Container(width: 1.5, height: 30, color: alpha(Colors.white, 0.6)),
          GestureDetector(
            onTap: () => widget.onNotice('Voice typing is not available yet'),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: alpha(Colors.white, 0.18),
              ),
              child: const Icon(Icons.mic_rounded, size: 24, color: _ink),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------ rows

  double _unit(double w) => (w - 9 * _gap) / 10;

  Widget _gapW() => const SizedBox(width: _gap);

  Widget _letterRow(String chars, double u, {double side = 0}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < chars.length; i++) ...[
          if (i > 0) _gapW(),
          _KeyCap(
            width: u,
            onTap: () => _type(chars[i]),
            child: Text(
              _layer == _Layer.letters && _shift > 0
                  ? chars[i].toUpperCase()
                  : chars[i],
              style: mcText(20, w: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }

  Widget _letters(double w) {
    final u = _unit(w);
    final side = (w - 7 * u - 8 * _gap) / 2;
    return Column(
      children: [
        _letterRow('qwertyuiop', u),
        const SizedBox(height: _rowGap),
        _letterRow('asdfghjkl', u),
        const SizedBox(height: _rowGap),
        Row(
          children: [
            _KeyCap(
              width: side,
              gradient: const LinearGradient(
                colors: [Color(0xFFB5E0FF), Color(0xFFCFB8FF)],
              ),
              onTap: () => setState(() => _shift = _shift == 0 ? 1 : 0),
              onDoubleTap: () => setState(() => _shift = 2),
              child: Icon(
                _shift == 2
                    ? Icons.keyboard_capslock_rounded
                    : Icons.arrow_upward_rounded,
                size: 26,
                color: _shift == 0 ? const Color(0xFF2B2A8C) : Mc.accent,
              ),
            ),
            _gapW(),
            for (final ch in 'zxcvbnm'.split('')) ...[
              _KeyCap(
                width: u,
                onTap: () => _type(ch),
                child: Text(_shift > 0 ? ch.toUpperCase() : ch,
                    style: mcText(20, w: FontWeight.w600)),
              ),
              _gapW(),
            ],
            _backspace(side),
          ],
        ),
        const SizedBox(height: _rowGap),
        _bottomRow(w, u, symbolsLabel: '?123'),
      ],
    );
  }

  Widget _symbols(double w) {
    final u = _unit(w);
    final side = (w - 7 * u - 8 * _gap) / 2;
    return Column(
      children: [
        _letterRow('1234567890', u),
        const SizedBox(height: _rowGap),
        _letterRow('-/:;()&@"', u),
        const SizedBox(height: _rowGap),
        Row(
          children: [
            _KeyCap(
              width: side,
              gradient: const LinearGradient(
                colors: [Color(0xFFB5E0FF), Color(0xFFCFB8FF)],
              ),
              onTap: () => _type('#'),
              child: Text('#', style: mcText(20, w: FontWeight.w700)),
            ),
            _gapW(),
            for (final ch in '.,?!\'%+'.split('')) ...[
              _KeyCap(
                width: u,
                onTap: () => _type(ch),
                child: Text(ch, style: mcText(20, w: FontWeight.w600)),
              ),
              _gapW(),
            ],
            _backspace(side),
          ],
        ),
        const SizedBox(height: _rowGap),
        _bottomRow(w, u, symbolsLabel: 'ABC'),
      ],
    );
  }

  Widget _emojiPanel(double w) {
    final u = _unit(w);
    return Column(
      children: [
        SizedBox(
          height: _keyH * 3 + _rowGap * 2,
          child: GlassBox(
            radius: 16,
            opacity: 0.3,
            glow: false,
            child: GridView.count(
              crossAxisCount: 8,
              padding: const EdgeInsets.all(4),
              children: [
                for (final e in _emoji)
                  GestureDetector(
                    onTap: () => widget.onText(e),
                    behavior: HitTestBehavior.opaque,
                    child: Center(
                        child: Text(e, style: const TextStyle(fontSize: 24))),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: _rowGap),
        _bottomRow(w, u, symbolsLabel: 'ABC'),
      ],
    );
  }

  Widget _backspace(double width) {
    return _KeyCap(
      width: width,
      gradient: const LinearGradient(
        colors: [Color(0xFFD9C0FF), Color(0xFFFFB9F0)],
      ),
      onTap: null,
      onPressStart: _startRepeat,
      onPressEnd: _stopRepeat,
      child: const Icon(Icons.backspace_outlined, size: 24, color: Mc.accent),
    );
  }

  Widget _bottomRow(double w, double u, {required String symbolsLabel}) {
    final wide = u * 1.45;
    return Row(
      children: [
        _KeyCap(
          width: wide,
          gradient: const LinearGradient(
            colors: [Color(0xFFFFC3EC), Color(0xFFD7C5FF)],
          ),
          onTap: () => setState(() {
            _layer = _layer == _Layer.letters ? _Layer.symbols : _Layer.letters;
          }),
          child: Text(symbolsLabel,
              style: mcText(15, w: FontWeight.w900, color: Mc.accent)),
        ),
        _gapW(),
        _KeyCap(
          width: u * 1.03,
          onTap: () => setState(() => _layer =
              _layer == _Layer.emoji ? _Layer.letters : _Layer.emoji),
          child: const Icon(Icons.sentiment_satisfied_alt_rounded,
              size: 25, color: _ink),
        ),
        _gapW(),
        _KeyCap(
          width: u * 0.9,
          onTap: () => _type(','),
          child: Text(',', style: mcText(22, w: FontWeight.w800)),
        ),
        _gapW(),
        Expanded(child: _space()),
        _gapW(),
        _KeyCap(
          width: u * 0.93,
          onTap: () => _type('.'),
          child: Text('.', style: mcText(22, w: FontWeight.w800)),
        ),
        _gapW(),
        _KeyCap(
          width: wide,
          gradient: const LinearGradient(
            colors: [Color(0xFFB5E0FF), Color(0xFFCFB8FF)],
          ),
          onTap: widget.onEnter,
          child: const Icon(Icons.keyboard_return_rounded,
              size: 26, color: Mc.accent),
        ),
      ],
    );
  }

  Widget _space() {
    return _KeyCap(
      onTap: () => _type(' '),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        alignment: Alignment.center,
        children: [
          const Align(
            alignment: Alignment(-0.8, -0.3),
            child: Sparkle(size: 9, color: Color(0xFFD7E9FF)),
          ),
          const Align(
            alignment: Alignment(0.75, -0.2),
            child: Sparkle(size: 10, color: Color(0xFFB9A2FF)),
          ),
          Positioned(
            bottom: -26,
            child: SizedBox(
              width: 66,
              height: 66,
              child: Image.asset('assets/avatars/dreamer.png'),
            ),
          ),
        ],
      ),
    );
  }
}

/// One glass key. Fires [onTap] on tap, or [onPressStart]/[onPressEnd] for
/// press-and-hold keys (backspace repeat).
class _KeyCap extends StatefulWidget {
  const _KeyCap({
    this.width,
    this.child,
    this.onTap,
    this.onDoubleTap,
    this.onPressStart,
    this.onPressEnd,
    this.gradient,
  });

  final double? width;
  final Widget? child;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onPressStart;
  final VoidCallback? onPressEnd;
  final Gradient? gradient;

  @override
  State<_KeyCap> createState() => _KeyCapState();
}

class _KeyCapState extends State<_KeyCap> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final holdKey = widget.onPressStart != null;
    return SizedBox(
      width: widget.width,
      height: _MochiKeyboardState._keyH,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: holdKey ? null : widget.onTap,
        onDoubleTap: widget.onDoubleTap,
        onLongPressStart: holdKey
            ? (_) {
                _set(true);
                widget.onPressStart!();
              }
            : null,
        onLongPressEnd: holdKey
            ? (_) {
                _set(false);
                widget.onPressEnd?.call();
              }
            : null,
        onLongPressCancel: holdKey ? () => widget.onPressEnd?.call() : null,
        child: AnimatedScale(
          scale: _down ? 0.94 : 1,
          duration: const Duration(milliseconds: 60),
          child: GlassBox(
            radius: 12,
            glow: false,
            opacity: _down ? 0.85 : 0.5,
            gradient: widget.gradient == null
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      for (final c in (widget.gradient as LinearGradient).colors)
                        _down ? c : alpha(c, 0.9),
                    ],
                  ),
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}
