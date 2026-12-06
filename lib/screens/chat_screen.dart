import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../controllers/chat_controller.dart';
import '../core/theme.dart';
import '../core/time_format.dart';
import '../models/models.dart';
import '../services/app_services.dart';
import '../services/app_settings.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/glass_box.dart';
import '../widgets/message_bubble.dart';
import '../widgets/mochi_avatar.dart';
import '../widgets/mochi_background.dart';
import '../widgets/mochi_keyboard.dart';
import 'files_screen.dart';
import 'media_screen.dart';

/// One-to-one conversation (design #3 and #4).
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.partner});
  final Partner partner;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ChatController>(
      create: (ctx) =>
          ChatController(s: ctx.read<AppServices>(), partner: partner),
      child: _ChatView(partner: partner),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({required this.partner});
  final Partner partner;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _kbVisible = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _notice(String m) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  // ---- text editing used by the Mochi keyboard
  TextSelection get _sel {
    final v = _text.value;
    return v.selection.isValid
        ? v.selection
        : TextSelection.collapsed(offset: v.text.length);
  }

  void _insert(String s) {
    final v = _text.value;
    final sel = _sel;
    final t = v.text.replaceRange(sel.start, sel.end, s);
    _text.value = TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: sel.start + s.length),
    );
  }

  void _backspace() {
    final v = _text.value;
    final sel = _sel;
    if (!sel.isCollapsed) {
      _insert('');
      return;
    }
    if (sel.start == 0) return;
    final before = v.text.substring(0, sel.start).characters.skipLast(1).toString();
    _text.value = TextEditingValue(
      text: before + v.text.substring(sel.start),
      selection: TextSelection.collapsed(offset: before.length),
    );
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    if (d?.text != null) _insert(d!.text!);
  }

  Future<void> _send() async {
    final text = _text.text;
    if (text.trim().isEmpty) return;
    _text.clear();
    final ctrl = context.read<ChatController>();
    final out = await ctrl.send(text);
    if (!mounted) return;
    switch (out) {
      case SendOutcome.ok:
        break;
      case SendOutcome.noGateway:
        _notice('Set the SMS gateway number in Settings first.');
      case SendOutcome.noPermission:
        _notice('SMS permission is needed to send while offline.');
      case SendOutcome.failed:
        _notice('Message could not be sent. Tap it to retry.');
    }
  }

  void _openKeyboardSettings() {
    final settings = context.read<AppSettings>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(12),
        child: GlassBox(
          radius: 26,
          opacity: 0.85,
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Keyboard', style: mcText(18, w: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(
                'The Mochi keyboard is Latin only. Switch to the system keyboard to type Burmese or other languages.',
                style: mcText(13.5, w: FontWeight.w600, color: Mc.muted),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  settings.update(mochiKeyboard: false);
                  Navigator.pop(ctx);
                  setState(() => _kbVisible = false);
                  _focus.requestFocus();
                },
                child: const Text('Use system keyboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<ChatController>();
    final settings = context.watch<AppSettings>();
    final mochiKb = settings.mochiKeyboard;
    final msgs = ctrl.messages;
    final route = ctrl.route;
    final me = context.read<AppServices>().repo.myUid;

    // chronological items with day chips
    final items = <Object>[];
    DateTime? last;
    for (final m in msgs) {
      if (last == null || !sameDay(last, m.createdAt)) {
        items.add(dayLabel(m.createdAt));
      }
      items.add(m);
      last = m.createdAt;
    }

    final safeBottom = MediaQuery.of(context).padding.bottom;
    final showKb = mochiKb && _kbVisible;

    return PopScope(
      canPop: !showKb,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && showKb) {
          setState(() => _kbVisible = false);
          _focus.unfocus();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: MochiBackground(
          kind: MochiBg.chat,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _header(ctrl),
                if (route != DeliveryRoute.internet) _banner(route),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () {
                      _focus.unfocus();
                      if (_kbVisible) setState(() => _kbVisible = false);
                    },
                    child: ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.only(top: 12, bottom: 8),
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final it = items[items.length - 1 - i];
                        if (it is String) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14, top: 4),
                            child: DayChip(it),
                          );
                        }
                        final m = it as ChatMessage;
                        return MessageBubble(
                          message: m,
                          mine: m.senderId == me,
                          partnerAvatar: widget.partner.chatAvatar,
                          onRetry: () => ctrl.retry(m),
                        );
                      },
                    ),
                  ),
                ),
                ChatInputBar(
                  controller: _text,
                  focusNode: _focus,
                  flat: showKb,
                  hint: route == DeliveryRoute.internet
                      ? 'Type a message...'
                      : 'Type an SMS message...',
                  keyboardType:
                      mochiKb ? TextInputType.none : TextInputType.multiline,
                  onFieldTap: mochiKb
                      ? () => setState(() => _kbVisible = true)
                      : null,
                  onPlus: () => _notice('Photo & file sharing is coming soon'),
                  onEmoji: () {
                    if (mochiKb) {
                      setState(() => _kbVisible = true);
                      _focus.requestFocus();
                    } else {
                      _notice('Use the emoji key on your keyboard');
                    }
                  },
                  onSend: _send,
                ),
                if (showKb)
                  MochiKeyboard(
                    onText: _insert,
                    onBackspace: _backspace,
                    onEnter: _send,
                    onPaste: _paste,
                    onSettings: _openKeyboardSettings,
                    onNotice: _notice,
                  )
                else
                  SizedBox(height: safeBottom > 0 ? safeBottom * 0.5 : 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _banner(DeliveryRoute route) {
    final android = route == DeliveryRoute.sms;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: GlassBox(
        radius: 16,
        opacity: 0.35,
        glow: false,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sms_rounded, size: 15, color: Mc.accent),
            const SizedBox(width: 6),
            Text(
              android
                  ? 'SMS mode - sending through the phone line'
                  : 'Offline - Send opens Messages with the text ready',
              style: mcText(12, w: FontWeight.w800, color: Mc.accent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(ChatController ctrl) {
    final p = widget.partner;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 6, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.chevron_left_rounded,
                color: Colors.white, size: 36),
          ),
          MochiAvatar(asset: p.chatAvatar, size: 46, online: p.isOnline),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: mcText(16, w: FontWeight.w800, color: Colors.white)),
                Text(ctrl.statusLine,
                    style: mcText(13,
                        w: FontWeight.w600, color: const Color(0xFFD9CBFF))),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _notice('Calls are not part of this build'),
            icon: const Icon(Icons.call_outlined, color: Colors.white, size: 26),
          ),
          IconButton(
            onPressed: () => _notice('Calls are not part of this build'),
            icon: const Icon(Icons.videocam_outlined,
                color: Colors.white, size: 28),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white, size: 26),
            onSelected: (v) {
              if (v == 'media') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const MediaScreen()));
              } else if (v == 'files') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const FilesScreen()));
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'media', child: Text('Shared Media')),
              PopupMenuItem(value: 'files', child: Text('Files')),
            ],
          ),
        ],
      ),
    );
  }
}
