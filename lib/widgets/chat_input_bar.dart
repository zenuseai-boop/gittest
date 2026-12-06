import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'glass_box.dart';

/// "+  [ Type a message…  :) ]  (send)"
class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSend,
    required this.onPlus,
    required this.onEmoji,
    required this.keyboardType,
    this.onFieldTap,
    this.hint = 'Type a message...',
    this.flat = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;
  final VoidCallback onPlus;
  final VoidCallback onEmoji;
  final TextInputType keyboardType;
  final VoidCallback? onFieldTap;
  final String hint;

  /// Drawn without the outer glass plate (used above the Mochi keyboard).
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        GestureDetector(
          onTap: onPlus,
          child: Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF9A6BFF), Color(0xFF6A4DF0)],
              ),
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: GlassBox(
            radius: 22,
            height: 40,
            opacity: 0.45,
            glow: false,
            padding: const EdgeInsets.only(left: 16, right: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    keyboardType: keyboardType,
                    minLines: 1,
                    maxLines: 3,
                    onTap: onFieldTap,
                    cursorColor: Mc.violet,
                    cursorWidth: 2,
                    style: mcText(15, w: FontWeight.w600),
                    decoration: InputDecoration.collapsed(
                      hintText: hint,
                      hintStyle: mcText(15,
                          w: FontWeight.w600, color: alpha(Mc.accent, 0.62)),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onEmoji,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.sentiment_satisfied_alt_rounded,
                        size: 24, color: Mc.accent),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 9),
        GestureDetector(
          onTap: onSend,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFA37BFF), Color(0xFF7F6CF2)],
              ),
              boxShadow: [
                BoxShadow(
                  color: alpha(Mc.violet, 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.send_outlined, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
    if (flat) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
        child: row,
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: GlassBox(
        radius: 30,
        opacity: 0.3,
        blur: 12,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: row,
      ),
    );
  }
}
