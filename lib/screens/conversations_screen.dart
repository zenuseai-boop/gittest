import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/home_controller.dart';
import '../core/constants.dart';
import '../core/phone.dart';
import '../core/theme.dart';
import '../core/time_format.dart';
import '../models/models.dart';
import '../services/app_services.dart';
import '../services/app_settings.dart';
import '../widgets/glass_box.dart';
import '../widgets/mochi_avatar.dart';
import 'chat_screen.dart';

/// Chat list (design #2). With [peopleMode] it is the Contacts tab: same
/// look, but shows each partner's phone number and the add-partner flow.
class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key, this.peopleMode = false});
  final bool peopleMode;

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  final TextEditingController _search = TextEditingController();
  int _filter = 0; // all, online, groups, calls

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addPartner() async {
    final s = context.read<AppServices>();
    final settings = context.read<AppSettings>();
    if (!s.repo.isDemo &&
        settings.partnerPhone.isNotEmpty &&
        kMaxPartners <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('This chat is private for two people.')));
      return;
    }
    final ctrl = TextEditingController();
    final phone = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Partner phone number'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(hintText: '+959...'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, normalizePhone(ctrl.text)),
              child: const Text('Add')),
        ],
      ),
    );
    if (phone == null || !mounted) return;
    if (!isValidPhone(phone)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Invalid phone number')));
      return;
    }
    await settings.update(partnerPhone: phone);
    try {
      await s.repo.upsertProfile(
          name: settings.name, phone: settings.myPhone, partnerPhone: phone);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeController>();
    var list = home.conversations;
    final q = _search.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where((c) =>
              c.partner.name.toLowerCase().contains(q) ||
              c.lastText.toLowerCase().contains(q))
          .toList();
    }
    if (_filter == 1) list = list.where((c) => c.partner.isOnline).toList();
    if (_filter >= 2) list = const [];

    final width = MediaQuery.of(context).size.width;
    return Stack(
      children: [
        // decorative mochi sprites from the mock-up
        Positioned(
          right: width * 0.158,
          top: MediaQuery.of(context).padding.top + 17,
          child: Image.asset('assets/sprites/mochi_top.png',
              width: 107, fit: BoxFit.contain),
        ),
        Positioned(
          right: 0,
          bottom: 78 + MediaQuery.of(context).padding.bottom * 0.45,
          child: Image.asset('assets/sprites/mochi_yellow.png',
              width: 121, fit: BoxFit.contain),
        ),
        Positioned(
          left: 0,
          bottom: 78 + MediaQuery.of(context).padding.bottom * 0.45,
          child: Image.asset('assets/sprites/mochi_apple.png',
              width: 100, fit: BoxFit.contain),
        ),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.peopleMode ? 'Contacts' : kChatsTitle,
                        style: mcText(30, w: FontWeight.w900, color: Colors.white),
                      ),
                    ),
                    GlassCircleButton(
                        icon: Icons.add_rounded, size: 36, iconSize: 24, onTap: _addPartner),
                    const SizedBox(width: 10),
                    GlassCircleButton(
                        icon: Icons.more_horiz_rounded,
                        size: 36,
                        iconSize: 22,
                        onTap: () => context.read<AppServices>().conn.check()),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: EdgeInsets.only(left: 20, right: width * 0.43),
                child: GlassBox(
                  radius: 20,
                  height: 39,
                  opacity: 0.3,
                  glow: false,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, size: 20, color: Mc.muted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          style: mcText(13, w: FontWeight.w600),
                          decoration: InputDecoration.collapsed(
                            hintText: 'Search chats or contacts...',
                            hintStyle: mcText(13,
                                w: FontWeight.w600, color: alpha(Mc.accent, 0.6)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _filters(),
              const SizedBox(height: 10),
              Expanded(
                child: list.isEmpty
                    ? _empty(home)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(0, 4, 0, 110),
                        itemCount: list.length,
                        itemBuilder: (_, i) => _Row(
                          c: list[i],
                          showPhone: widget.peopleMode,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _empty(HomeController home) {
    String msg = 'No conversations yet';
    if (_filter >= 2) msg = 'Coming soon';
    if (home.waitingForPartner) {
      msg = 'Waiting for your partner to open the app\nand register with their number.';
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(msg,
            textAlign: TextAlign.center,
            style: mcText(15, w: FontWeight.w700, color: Mc.muted)),
      ),
    );
  }

  Widget _filters() {
    final labels = ['All', 'Online', 'Groups', 'Calls'];
    return SizedBox(
      height: 30,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(width: 11),
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => setState(() => _filter = i),
          child: GlassBox(
            radius: 15,
            opacity: i == _filter ? 0.85 : 0.3,
            glow: false,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                if (i == 1) ...[
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                        color: Mc.online, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(labels[i],
                    style: mcText(14.5, w: FontWeight.w800, color: Mc.accent)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.c, required this.showPhone});
  final Conversation c;
  final bool showPhone;

  @override
  Widget build(BuildContext context) {
    final p = c.partner;
    return InkWell(
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => ChatScreen(partner: p)));
      },
      child: SizedBox(
        height: 64,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21),
          child: Row(
            children: [
              MochiAvatar(asset: p.avatar, size: 56, online: p.isOnline),
              const SizedBox(width: 17),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: mcText(16.5, w: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text(
                      showPhone && p.phone.isNotEmpty ? p.phone : c.lastText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: mcText(14, w: FontWeight.w600, color: Mc.muted),
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (c.lastAt != null)
                    Text(listStamp(c.lastAt!),
                        style: mcText(12.5, w: FontWeight.w600, color: Mc.muted)),
                  if (c.unread > 0) ...[
                    const SizedBox(height: 5),
                    Container(
                      constraints:
                          const BoxConstraints(minWidth: 19, minHeight: 19),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C4DFF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text('${c.unread}',
                          style: mcText(11.5,
                              w: FontWeight.w800, color: Colors.white)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
