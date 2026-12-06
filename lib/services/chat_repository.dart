import '../models/models.dart';

/// Storage/transport behind the chat. Two implementations:
/// [FirebaseChatRepository] (real) and [DemoChatRepository] (UI preview).
abstract class ChatRepository {
  bool get isDemo;

  /// True once a user is signed in (works offline from the cached session).
  bool get ready;
  String get myUid;

  String chatIdWith(String otherUid);

  Future<String> ensureSignedIn();
  Future<void> upsertProfile({
    required String name,
    required String phone,
    required String partnerPhone,
  });
  Future<void> heartbeat();
  Future<void> saveFcmToken(String token);

  Stream<List<Partner>> watchPartners(List<String> phones);
  Stream<List<ChatMeta>> watchChatMetas();
  Stream<List<ChatMessage>> watchMessages(String chatId);

  /// Makes sure `chats/{chatId}` exists (needed by the security rules).
  Future<void> ensureChat(String partnerUid);

  /// Normal send. The returned future completes when the server acknowledged
  /// the write, which may be much later while offline (Firestore queues it).
  Future<void> sendMessage(ChatMessage m);

  /// Used to push messages that travelled over SMS into the cloud history.
  /// Returns false when the gateway had already stored the message.
  Future<bool> upsertFromSms(ChatMessage m);
  Future<bool> messageExists(String chatId, String id);

  Future<void> markRead(String chatId);

  /// While the app is open, acknowledge incoming messages as delivered so the
  /// server does not send the SMS fallback.
  void startDeliveryAcks();
  void stopDeliveryAcks();
}
