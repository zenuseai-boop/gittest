import 'dart:convert';
import 'dart:math';

import '../core/constants.dart';

/// How a message travelled.
enum MsgVia { internet, sms }

enum MsgStatus { sending, sent, delivered, read, failed }

String newMessageId() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final r = Random.secure();
  return List.generate(8, (_) => chars[r.nextInt(chars.length)]).join();
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.receiverId,
    required this.text,
    required this.createdAt,
    this.via = MsgVia.internet,
    this.status = MsgStatus.sent,
  });

  final String id;
  final String chatId;
  final String senderId;
  final String receiverId;
  final String text;
  final DateTime createdAt;
  final MsgVia via;
  final MsgStatus status;

  int get clientTs => createdAt.millisecondsSinceEpoch;

  ChatMessage copyWith({MsgStatus? status, MsgVia? via}) => ChatMessage(
        id: id,
        chatId: chatId,
        senderId: senderId,
        receiverId: receiverId,
        text: text,
        createdAt: createdAt,
        via: via ?? this.via,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'chatId': chatId,
        'senderId': senderId,
        'receiverId': receiverId,
        'text': text,
        'ts': clientTs,
        'via': via.name,
        'status': status.name,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String,
        chatId: j['chatId'] as String,
        senderId: j['senderId'] as String,
        receiverId: j['receiverId'] as String,
        text: j['text'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['ts'] as int),
        via: MsgVia.values.firstWhere((v) => v.name == j['via'],
            orElse: () => MsgVia.internet),
        status: MsgStatus.values.firstWhere((v) => v.name == j['status'],
            orElse: () => MsgStatus.sent),
      );
}

/// Bundled mochi avatars used when a partner has no picture of his own.
class Avatars {
  Avatars._();
  static const List<String> mochis = [
    'assets/avatars/dreamer.png',
    'assets/avatars/cherry.png',
    'assets/avatars/minty.png',
    'assets/avatars/cocoa.png',
  ];

  static String forSeed(String seed) {
    var h = 0;
    for (final c in seed.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return mochis[h % mochis.length];
  }
}

class Partner {
  const Partner({
    required this.uid,
    required this.name,
    required this.phone,
    this.platform = '',
    this.lastSeen,
    this.avatarAsset,
    this.chatAvatarAsset,
    this.forcedOnline,
  });

  final String uid;
  final String name;
  final String phone;

  /// `android` | `ios` | ''
  final String platform;
  final DateTime? lastSeen;
  final String? avatarAsset;

  /// Optional different picture for the chat header / bubbles.
  final String? chatAvatarAsset;

  /// Demo data only.
  final bool? forcedOnline;

  bool get isOnline =>
      forcedOnline ??
      (lastSeen != null &&
          DateTime.now().difference(lastSeen!) < kPresenceStale);

  String get avatar => avatarAsset ?? Avatars.forSeed(uid);
  String get chatAvatar => chatAvatarAsset ?? avatar;

  Map<String, dynamic> toJson() =>
      {'uid': uid, 'name': name, 'phone': phone, 'platform': platform};

  factory Partner.fromJson(Map<String, dynamic> j) => Partner(
        uid: j['uid'] as String,
        name: j['name'] as String,
        phone: (j['phone'] as String?) ?? '',
        platform: (j['platform'] as String?) ?? '',
      );

  String encode() => jsonEncode(toJson());
}

/// Raw chat document (`chats/{chatId}`).
class ChatMeta {
  const ChatMeta({
    required this.chatId,
    required this.lastText,
    required this.lastAt,
    required this.lastSender,
    required this.unread,
  });

  final String chatId;
  final String lastText;
  final DateTime? lastAt;
  final String lastSender;
  final int unread;
}

/// Row of the chat list: a partner joined with his chat document.
class Conversation {
  const Conversation({
    required this.chatId,
    required this.partner,
    required this.lastText,
    required this.lastAt,
    required this.unread,
  });

  final String chatId;
  final Partner partner;
  final String lastText;
  final DateTime? lastAt;
  final int unread;
}

enum MediaKind { photo, video, file }

class MediaItem {
  const MediaItem(this.asset, this.kind, this.label);
  final String asset;
  final MediaKind kind;

  /// `2.4 MB` for photos/files, `0:12` for videos.
  final String label;
}
