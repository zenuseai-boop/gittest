import 'dart:async';

import '../models/models.dart';
import 'chat_repository.dart';

/// In-memory repository that reproduces the design mock-ups. Used when
/// Firebase is not configured yet (or with `--dart-define=DEMO=true`).
class DemoChatRepository implements ChatRepository {
  DemoChatRepository() {
    _seed();
  }

  static const String _me = 'me';
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final Map<String, List<ChatMessage>> _messages = {};
  final Map<String, ChatMeta> _metas = {};
  late final List<Partner> _partners;

  @override
  bool get isDemo => true;
  @override
  bool get ready => true;
  @override
  String get myUid => _me;

  @override
  String chatIdWith(String otherUid) => 'demo_$otherUid';

  void _seed() {
    final now = DateTime.now();
    DateTime at(int daysAgo, int h, int m) {
      final d = now.subtract(Duration(days: daysAgo));
      return DateTime(d.year, d.month, d.day, h, m);
    }

    Partner p(String id, String name, String asset,
            {bool online = false, String? chatAsset}) =>
        Partner(
          uid: id,
          name: name,
          phone: '+959000000$id',
          platform: 'ios',
          avatarAsset: asset,
          chatAvatarAsset: chatAsset,
          forcedOnline: online,
        );

    _partners = [
      p('1', 'Mochi Friend', 'assets/avatars/mochi_friend.png',
          online: true, chatAsset: 'assets/avatars/mochi_chat.png'),
      p('2', 'Aizawa', 'assets/avatars/aizawa.png'),
      p('3', 'Dreamer', 'assets/avatars/dreamer.png', online: true),
      p('4', 'Skyline', 'assets/avatars/skyline.png'),
      p('5', 'Cherry', 'assets/avatars/cherry.png'),
      p('6', 'Luna', 'assets/avatars/luna.png'),
      p('7', 'Minty', 'assets/avatars/minty.png'),
      p('8', 'Cocoa', 'assets/avatars/cocoa.png'),
    ];

    void meta(String id, String text, DateTime when, {int unread = 0}) {
      _metas[chatIdWith(id)] = ChatMeta(
        chatId: chatIdWith(id),
        lastText: text,
        lastAt: when,
        lastSender: id,
        unread: unread,
      );
    }

    meta('1', 'Hey! 👋', at(0, 9, 41), unread: 1);
    meta('2', 'See you later~', at(0, 9, 32), unread: 3);
    meta('3', 'Okay! 👍', at(1, 18, 20));
    meta('4', 'Sent a sticker 💜', at(1, 12, 5));
    meta('5', 'Thanks! 💕', at(2, 20, 11));
    meta('6', 'Good night 🌙', at(3, 23, 40));
    meta('7', 'Sounds good! ✨', at(4, 14, 2), unread: 2);
    meta('8', 'Haha 😂', at(5, 10, 30));

    final c = chatIdWith('1');
    ChatMessage m(String id, bool mine, String text, int h, int min,
            MsgStatus st) =>
        ChatMessage(
          id: id,
          chatId: c,
          senderId: mine ? _me : '1',
          receiverId: mine ? '1' : _me,
          text: text,
          createdAt: at(0, h, min),
          status: st,
        );
    _messages[c] = [
      m('d1aaaaaa', false, 'Hey! 👋', 9, 41, MsgStatus.read),
      m('d2aaaaaa', true, 'Hello! ✨', 9, 42, MsgStatus.delivered),
      m('d3aaaaaa', false, 'How are you today? 💜', 9, 41, MsgStatus.read),
      m('d4aaaaaa', true, "I'm good! 😊", 9, 44, MsgStatus.delivered),
      m('d5aaaaaa', false, "Great! Let's chat~ ✨", 9, 45, MsgStatus.read),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<String> ensureSignedIn() async => _me;

  @override
  Future<void> upsertProfile({
    required String name,
    required String phone,
    required String partnerPhone,
  }) async {}

  @override
  Future<void> heartbeat() async {}

  @override
  Future<void> saveFcmToken(String token) async {}

  @override
  Stream<List<Partner>> watchPartners(List<String> phones) =>
      Stream.value(_partners);

  @override
  Stream<List<ChatMeta>> watchChatMetas() async* {
    yield _metas.values.toList();
    await for (final _ in _changes.stream) {
      yield _metas.values.toList();
    }
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String chatId) async* {
    yield List.of(_messages[chatId] ?? const <ChatMessage>[]);
    await for (final _ in _changes.stream) {
      yield List.of(_messages[chatId] ?? const <ChatMessage>[]);
    }
  }

  @override
  Future<void> ensureChat(String partnerUid) async {}

  @override
  Future<void> sendMessage(ChatMessage m) async {
    final list = _messages.putIfAbsent(m.chatId, () => []);
    list.add(m.copyWith(status: MsgStatus.delivered));
    _metas[m.chatId] = ChatMeta(
      chatId: m.chatId,
      lastText: m.text,
      lastAt: m.createdAt,
      lastSender: m.senderId,
      unread: 0,
    );
    _changes.add(null);
  }

  @override
  Future<bool> upsertFromSms(ChatMessage m) async {
    await sendMessage(m);
    return true;
  }

  @override
  Future<bool> messageExists(String chatId, String id) async =>
      (_messages[chatId] ?? const <ChatMessage>[]).any((m) => m.id == id);

  @override
  Future<void> markRead(String chatId) async {
    final meta = _metas[chatId];
    if (meta != null && meta.unread != 0) {
      _metas[chatId] = ChatMeta(
        chatId: chatId,
        lastText: meta.lastText,
        lastAt: meta.lastAt,
        lastSender: meta.lastSender,
        unread: 0,
      );
      _changes.add(null);
    }
  }

  @override
  void startDeliveryAcks() {}

  @override
  void stopDeliveryAcks() {}
}
