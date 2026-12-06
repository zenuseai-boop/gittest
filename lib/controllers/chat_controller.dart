import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/app_services.dart';

/// One open conversation: merges the cloud history with local-only (SMS)
/// messages and decides how a new message is delivered.
class ChatController extends ChangeNotifier {
  ChatController({required this.s, required this.partner}) {
    chatId = s.repo.chatIdWith(partner.uid);
    s.local.addListener(_onChange);
    s.conn.addListener(_onChange);
    s.settings.addListener(_onChange);
    unawaited(s.repo.ensureChat(partner.uid).catchError((Object e) {
      debugPrint('ensureChat: $e');
    }));
    _subscribe();
  }

  final AppServices s;
  final Partner partner;
  late final String chatId;

  List<ChatMessage> _remote = const [];
  StreamSubscription<List<ChatMessage>>? _sub;
  Timer? _retry;
  bool _disposed = false;

  void _subscribe() {
    _sub?.cancel();
    _sub = s.repo.watchMessages(chatId).listen((list) {
      _remote = list;
      _dropLocalDuplicates();
      _markReadIfNeeded();
      _onChange();
    }, onError: (Object e) {
      // e.g. permission-denied while the chat document is still being created
      debugPrint('messages error: $e');
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 3), () {
        if (!_disposed) _subscribe();
      });
    });
  }

  void _onChange() {
    if (!_disposed) notifyListeners();
  }

  void _dropLocalDuplicates() {
    final ids = _remote.map((m) => m.id).toSet();
    for (final m in s.local.forChat(chatId)) {
      if (ids.contains(m.id)) s.local.remove(chatId, m.id);
    }
  }

  void _markReadIfNeeded() {
    final unread = _remote.any(
        (m) => m.senderId == partner.uid && m.status != MsgStatus.read);
    if (unread && s.conn.online) {
      s.repo.markRead(chatId).catchError((Object e) {
        debugPrint('markRead: $e');
      });
    }
  }

  /// Cloud history + local-only messages, oldest first.
  List<ChatMessage> get messages {
    final byId = <String, ChatMessage>{for (final m in _remote) m.id: m};
    for (final m in s.local.forChat(chatId)) {
      byId.putIfAbsent(m.id, () => m);
    }
    final list = byId.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  DeliveryRoute get route => s.route;

  /// Header subtitle under the partner's name.
  String get statusLine {
    if (partner.isOnline) return 'Online';
    final offline = route != DeliveryRoute.internet;
    if (offline) return 'SMS mode';
    return 'Offline';
  }

  Future<SendOutcome> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return SendOutcome.ok;
    final r = route;
    final msg = ChatMessage(
      id: newMessageId(),
      chatId: chatId,
      senderId: s.repo.myUid,
      receiverId: partner.uid,
      text: text,
      createdAt: DateTime.now(),
      via: r == DeliveryRoute.internet ? MsgVia.internet : MsgVia.sms,
      status: MsgStatus.sending,
    );
    switch (r) {
      case DeliveryRoute.internet:
        unawaited(s.sendViaInternet(msg));
        return SendOutcome.ok;
      case DeliveryRoute.sms:
        return s.sendViaSms(msg);
      case DeliveryRoute.composer:
        return s.sendViaComposer(msg);
    }
  }

  /// Tap on a failed bubble.
  Future<SendOutcome> retry(ChatMessage m) {
    switch (route) {
      case DeliveryRoute.internet:
        return s.sendViaInternet(m).then((_) => SendOutcome.ok);
      case DeliveryRoute.sms:
        return s.sendViaSms(m);
      case DeliveryRoute.composer:
        return s.sendViaComposer(m);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _sub?.cancel();
    s.local.removeListener(_onChange);
    s.conn.removeListener(_onChange);
    s.settings.removeListener(_onChange);
    super.dispose();
  }
}
