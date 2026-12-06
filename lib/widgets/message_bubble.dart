import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/time_format.dart';
import '../models/models.dart';
import 'glass_box.dart';
import 'mochi_avatar.dart';

/// "Today" pill between days.
class DayChip extends StatelessWidget {
  const DayChip(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassBox(
        radius: 14,
        opacity: 0.32,
        glow: false,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Text(
          label,
          style: mcText(13, w: FontWeight.w700, color: const Color(0xFF5B3FA8)),
        ),
      ),
    );
  }
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.mine,
    required this.partnerAvatar,
    this.onRetry,
  });

  final ChatMessage message;
  final bool mine;
  final String partnerAvatar;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.of(context).size.width * 0.68;
    return mine ? _outgoing(maxW) : _incoming(maxW);
  }

  Widget _incoming(double maxW) {
    return Padding(
      padding: const EdgeInsets.only(left: 15, right: 15, bottom: 14),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MochiAvatar(asset: partnerAvatar, size: 39, ring: false),
            const SizedBox(width: 11),
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: GlassBox(
                  radius: 22,
                  opacity: 0.42,
                  glow: false,
                  padding: const EdgeInsets.fromLTRB(17, 9, 17, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.text,
                        style: mcText(15.5, w: FontWeight.w800, height: 1.2),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _stamp(),
                        style: mcText(11.5,
                            w: FontWeight.w600, color: Mc.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _stamp() =>
      message.via == MsgVia.sms
          ? '${clockLabel(message.createdAt)} · SMS'
          : clockLabel(message.createdAt);

  Widget _outgoing(double maxW) {
    return Padding(
      padding: const EdgeInsets.only(left: 15, right: 12, bottom: 12),
      child: Align(
        alignment: Alignment.centerRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxW),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [Mc.violet, Mc.periwinkle],
                        ),
                        border: Border.all(
                            color: alpha(Colors.white, 0.55), width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: alpha(Mc.violet, 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Text(
                        message.text,
                        style: mcText(15.5,
                            w: FontWeight.w800,
                            color: Colors.white,
                            height: 1.2),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _statusIcon(),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 24),
              child: Text(
                _stamp(),
                style: mcText(11.5, w: FontWeight.w600, color: Mc.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusIcon() {
    switch (message.status) {
      case MsgStatus.sending:
        return Icon(Icons.access_time_rounded,
            size: 16, color: alpha(Mc.muted, 0.8));
      case MsgStatus.sent:
        return Icon(Icons.done_rounded, size: 18, color: alpha(Mc.muted, 0.9));
      case MsgStatus.delivered:
        return Icon(Icons.done_all_rounded,
            size: 18, color: alpha(Mc.muted, 0.9));
      case MsgStatus.read:
        return const Icon(Icons.done_all_rounded, size: 18, color: Mc.violet);
      case MsgStatus.failed:
        return GestureDetector(
          onTap: onRetry,
          child: const Icon(Icons.error_rounded,
              size: 20, color: Color(0xFFE5484D)),
        );
    }
  }
}
