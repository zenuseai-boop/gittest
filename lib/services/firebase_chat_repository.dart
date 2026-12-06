import 'dart:async';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'chat_repository.dart';

/// Firestore schema
///
///   users/{uid}            name, phone, partnerPhone, platform, fcmToken, lastSeen
///   chats/{a_b}            members[2], lastText, lastAt(ms), lastSender, unread{uid:n}
///   chats/{a_b}/messages/{id}
///                          senderId, receiverId, text, clientTs(ms), via,
///                          createdAt, deliveredAt, readAt, smsFallback*
class FirebaseChatRepository implements ChatRepository {
  FirebaseChatRepository()
      : _db = FirebaseFirestore.instance,
        _auth = FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ackSub;

  @override
  bool get isDemo => false;

  @override
  bool get ready => _auth.currentUser != null;

  @override
  String get myUid => _auth.currentUser!.uid;

  String get _platform => Platform.isAndroid ? 'android' : 'ios';

  DocumentReference<Map<String, dynamic>> _chat(String id) =>
      _db.collection('chats').doc(id);

  DocumentReference<Map<String, dynamic>> _msg(String chatId, String id) =>
      _chat(chatId).collection('messages').doc(id);

  @override
  String chatIdWith(String otherUid) {
    final ids = [myUid, otherUid]..sort();
    return ids.join('_');
  }

  @override
  Future<String> ensureSignedIn() async {
    if (_auth.currentUser == null) {
      await _auth.signInAnonymously();
    }
    return _auth.currentUser!.uid;
  }

  @override
  Future<void> upsertProfile({
    required String name,
    required String phone,
    required String partnerPhone,
  }) {
    return _db.collection('users').doc(myUid).set({
      'name': name,
      'phone': phone,
      'partnerPhone': partnerPhone,
      'platform': _platform,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> heartbeat() {
    if (!ready) return Future.value();
    return _db
        .collection('users')
        .doc(myUid)
        .set({'lastSeen': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }

  @override
  Future<void> saveFcmToken(String token) {
    return _db.collection('users').doc(myUid).set(
        {'fcmToken': token, 'platform': _platform}, SetOptions(merge: true));
  }

  @override
  Stream<List<Partner>> watchPartners(List<String> phones) {
    if (phones.isEmpty) return Stream.value(const <Partner>[]);
    return _db
        .collection('users')
        .where('phone', whereIn: phones)
        .snapshots()
        .map((s) => s.docs.where((d) => d.id != myUid).map(_toPartner).toList());
  }

  Partner _toPartner(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final ls = m['lastSeen'];
    final name = (m['name'] as String?)?.trim() ?? '';
    return Partner(
      uid: d.id,
      name: name.isEmpty ? 'Friend' : name,
      phone: (m['phone'] as String?) ?? '',
      platform: (m['platform'] as String?) ?? '',
      lastSeen: ls is Timestamp ? ls.toDate() : null,
    );
  }

  @override
  Stream<List<ChatMeta>> watchChatMetas() {
    return _db
        .collection('chats')
        .where('members', arrayContains: myUid)
        .snapshots()
        .map((s) => s.docs.map((d) {
              final m = d.data();
              final unreadMap = m['unread'];
              final unread = unreadMap is Map ? unreadMap[myUid] : null;
              final lastAt = m['lastAt'];
              return ChatMeta(
                chatId: d.id,
                lastText: (m['lastText'] as String?) ?? '',
                lastAt: lastAt is num
                    ? DateTime.fromMillisecondsSinceEpoch(lastAt.toInt())
                    : null,
                lastSender: (m['lastSender'] as String?) ?? '',
                unread: unread is num ? unread.toInt() : 0,
              );
            }).toList());
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _chat(chatId)
        .collection('messages')
        .orderBy('clientTs')
        .snapshots(includeMetadataChanges: true)
        .map((s) => s.docs.map((d) => _toMessage(d, chatId)).toList());
  }

  ChatMessage _toMessage(
      QueryDocumentSnapshot<Map<String, dynamic>> d, String chatId) {
    final m = d.data();
    final ts = (m['clientTs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    MsgStatus status;
    if (d.metadata.hasPendingWrites) {
      status = MsgStatus.sending;
    } else if (m['readAt'] != null) {
      status = MsgStatus.read;
    } else if (m['deliveredAt'] != null) {
      status = MsgStatus.delivered;
    } else {
      status = MsgStatus.sent;
    }
    return ChatMessage(
      id: d.id,
      chatId: chatId,
      senderId: (m['senderId'] as String?) ?? '',
      receiverId: (m['receiverId'] as String?) ?? '',
      text: (m['text'] as String?) ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(ts),
      via: m['via'] == 'sms' ? MsgVia.sms : MsgVia.internet,
      status: status,
    );
  }

  @override
  Future<void> ensureChat(String partnerUid) {
    final ids = [myUid, partnerUid]..sort();
    return _chat(ids.join('_')).set({'members': ids}, SetOptions(merge: true));
  }

  Map<String, dynamic> _msgData(ChatMessage m) => {
        'senderId': m.senderId,
        'receiverId': m.receiverId,
        'text': m.text,
        'clientTs': m.clientTs,
        'via': m.via.name,
        'createdAt': FieldValue.serverTimestamp(),
      };

  Map<String, dynamic> _chatData(ChatMessage m) => {
        'members': [m.senderId, m.receiverId]..sort(),
        'lastText': m.text,
        'lastAt': m.clientTs,
        'lastSender': m.senderId,
        'unread': {m.receiverId: FieldValue.increment(1)},
      };

  @override
  Future<void> sendMessage(ChatMessage m) {
    final batch = _db.batch();
    batch.set(_chat(m.chatId), _chatData(m), SetOptions(merge: true));
    batch.set(_msg(m.chatId, m.id), _msgData(m));
    return batch.commit();
  }

  @override
  Future<bool> upsertFromSms(ChatMessage m) {
    return _db.runTransaction<bool>((tx) async {
      final ref = _msg(m.chatId, m.id);
      final snap = await tx.get(ref);
      if (snap.exists) return false; // the SMS gateway was faster
      tx.set(_chat(m.chatId), _chatData(m), SetOptions(merge: true));
      tx.set(ref, _msgData(m));
      return true;
    });
  }

  @override
  Future<bool> messageExists(String chatId, String id) async {
    final snap = await _msg(chatId, id).get();
    return snap.exists;
  }

  @override
  Future<void> markRead(String chatId) async {
    final chatRef = _chat(chatId);
    await chatRef.set({
      'unread': {myUid: 0}
    }, SetOptions(merge: true));
    final q = await chatRef
        .collection('messages')
        .where('receiverId', isEqualTo: myUid)
        .where('readAt', isNull: true)
        .get();
    if (q.docs.isEmpty) return;
    final batch = _db.batch();
    for (final d in q.docs) {
      final delivered = d.data()['deliveredAt'];
      batch.update(d.reference, {
        'readAt': FieldValue.serverTimestamp(),
        'deliveredAt': delivered ?? FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  @override
  void startDeliveryAcks() {
    if (_ackSub != null || !ready) return;
    _ackSub = _db
        .collectionGroup('messages')
        .where('receiverId', isEqualTo: myUid)
        .where('deliveredAt', isNull: true)
        .snapshots()
        .listen((snap) {
      final batch = _db.batch();
      var n = 0;
      for (final d in snap.docs) {
        if (d.metadata.hasPendingWrites) continue;
        batch.update(d.reference, {'deliveredAt': FieldValue.serverTimestamp()});
        n++;
      }
      if (n == 0) return;
      batch.commit().catchError((Object e) {
        debugPrint('delivery ack failed: $e');
      });
    }, onError: (Object e) {
      debugPrint('delivery ack stream error: $e');
      _ackSub = null;
    });
  }

  @override
  void stopDeliveryAcks() {
    _ackSub?.cancel();
    _ackSub = null;
  }
}
