import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'sms_codec.dart';

/// Dart side of the native Android SMS bridge (see
/// `android/app/src/main/kotlin/com/mochichat/app`).
///
///  * [send]        - sends a text through `SmsManager` (multipart aware)
///  * [peekInbox]   - bridge SMS captured by the manifest-registered
///                    `SmsReceiver`, even while the app was closed
///  * [ackInbox]    - removes messages that were stored on the Dart side
///  * [onIncoming]  - fires when a new bridge SMS arrives while the app runs
///
/// On iOS everything is a no-op (iOS apps cannot send/receive SMS silently).
class SmsBridge {
  static const MethodChannel _method = MethodChannel('mochichat/sms');
  static const EventChannel _events = EventChannel('mochichat/sms_events');

  bool get supported => Platform.isAndroid;

  Stream<void> get onIncoming {
    if (!supported) return const Stream<void>.empty();
    return _events.receiveBroadcastStream().map((_) {});
  }

  Future<bool> send(String to, String body) async {
    if (!supported) return false;
    try {
      return await _method
              .invokeMethod<bool>('sendSms', {'to': to, 'body': body}) ??
          false;
    } on PlatformException catch (e) {
      debugPrint('sendSms failed: ${e.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<List<SmsPayload>> peekInbox() async {
    if (!supported) return const [];
    try {
      final raw = await _method.invokeListMethod<Map<Object?, Object?>>('peekInbox') ??
          const <Map<Object?, Object?>>[];
      final out = <SmsPayload>[];
      for (final m in raw) {
        final id = m['id'] as String?;
        final ts = m['ts'] as int?;
        final text = m['text'] as String?;
        if (id == null || ts == null || text == null) continue;
        out.add(SmsPayload(
          id: id,
          ts: DateTime.fromMillisecondsSinceEpoch(ts * 1000),
          text: text,
        ));
      }
      return out;
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  Future<void> ackInbox(List<String> ids) async {
    if (!supported || ids.isEmpty) return;
    try {
      await _method.invokeMethod<void>('ackInbox', {'ids': ids});
    } on PlatformException {
      // ignore
    } on MissingPluginException {
      // ignore
    }
  }

  /// Lets the native receiver show "<name>" as the notification title.
  Future<void> setPartnerName(String name) async {
    if (!supported) return;
    try {
      await _method.invokeMethod<void>('setPartnerName', {'name': name});
    } on PlatformException {
      // ignore
    } on MissingPluginException {
      // ignore
    }
  }
}
