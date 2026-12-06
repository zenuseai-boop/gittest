import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'chat_repository.dart';

/// Runs in a background isolate when a push arrives while the app is not in
/// the foreground. It acknowledges the delivery so the server does not fall
/// back to SMS for a phone that is in fact online.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  final chatId = message.data['chatId'] as String?;
  final id = message.data['messageId'] as String?;
  if (chatId == null || id == null) return;
  try {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ??
        await auth
            .authStateChanges()
            .firstWhere((u) => u != null)
            .timeout(const Duration(seconds: 6));
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(id)
        .update({'deliveredAt': FieldValue.serverTimestamp()});
  } catch (e) {
    debugPrint('background ack failed: $e');
  }
}

/// FCM (Android) / APNs-through-FCM (iOS) registration.
class MessagingService {
  StreamSubscription<String>? _tokenSub;

  Future<void> start(ChatRepository repo) async {
    try {
      final fm = FirebaseMessaging.instance;
      await fm.requestPermission(alert: true, badge: true, sound: true);
      final token = await fm.getToken();
      if (token != null) await repo.saveFcmToken(token);
      _tokenSub ??= fm.onTokenRefresh.listen((t) {
        repo.saveFcmToken(t).catchError((Object e) {
          debugPrint('token refresh save failed: $e');
        });
      });
    } catch (e) {
      // e.g. iOS simulator without APNs, or no Play services.
      debugPrint('FCM setup skipped: $e');
    }
  }

  void dispose() => _tokenSub?.cancel();
}
