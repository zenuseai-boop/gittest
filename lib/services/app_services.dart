import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

import '../bridge/sms_bridge.dart';
import '../bridge/sms_codec.dart';
import '../bridge/sms_composer.dart';
import '../models/models.dart';
import 'app_settings.dart';
import 'chat_repository.dart';
import 'connectivity_service.dart';
import 'local_message_store.dart';
import 'messaging_service.dart';

/// Which way an outgoing message will travel right now.
enum DeliveryRoute { internet, sms, composer }

enum SendOutcome { ok, noGateway, noPermission, failed }

/// Glue between settings, connectivity, repository and the SMS bridge.
class AppServices with WidgetsBindingObserver {
  AppServices({
    required this.settings,
    required this.local,
    required this.repo,
    required this.conn,
    required this.sms,
    required this.messaging,
  });

  final AppSettings settings;
  final LocalMessageStore local;
  final ChatRepository repo;
  final ConnectivityService conn;
  final SmsBridge sms;
  final MessagingService messaging;

  Timer? _heartbeat;
  StreamSubscription<void>? _smsSub;
  bool _flushing = false;
  bool _started = false;

  bool get isAndroid => Platform.isAndroid;

  // ---------------------------------------------------------------- routing

  /// Smart switching: Internet when it works, otherwise SMS (Android) or the
  /// prefilled Messages composer (iOS).
  DeliveryRoute get route {
    final offlineRoute =
        isAndroid ? DeliveryRoute.sms : DeliveryRoute.composer;
    switch (settings.mode) {
      case BridgeMode.forceInternet:
        return DeliveryRoute.internet;
      case BridgeMode.forceSms:
        return offlineRoute;
      case BridgeMode.auto:
        return conn.online ? DeliveryRoute.internet : offlineRoute;
    }
  }

  // -------------------------------------------------------------- lifecycle

  Future<void> start() async {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    conn.addListener(_onConnectivity);
    _smsSub = sms.onIncoming.listen((_) => pumpIncomingSms());
    await resume();
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    conn.removeListener(_onConnectivity);
    _smsSub?.cancel();
    _heartbeat?.cancel();
    messaging.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      resume();
    } else if (state == AppLifecycleState.paused) {
      _heartbeat?.cancel();
      _heartbeat = null;
      repo.stopDeliveryAcks();
    }
  }

  /// Call after sign-in/setup and whenever the app returns to the foreground.
  Future<void> resume() async {
    if (!repo.ready) return;
    await pumpIncomingSms();
    _beat();
    _heartbeat ??= Timer.periodic(const Duration(seconds: 30), (_) => _beat());
    if (conn.online) {
      repo.startDeliveryAcks();
      unawaited(flushLocal());
    }
  }

  void _beat() {
    if (!conn.online || !repo.ready) return;
    repo.heartbeat().catchError((Object e) {
      debugPrint('heartbeat failed: $e');
    });
  }

  void _onConnectivity() {
    if (!repo.ready) return;
    if (conn.online) {
      _beat();
      repo.startDeliveryAcks();
      unawaited(flushLocal());
    } else {
      repo.stopDeliveryAcks();
    }
  }

  // --------------------------------------------------------------- incoming

  /// Moves bridge SMS captured natively (possibly while the app was closed)
  /// into the local store.
  Future<void> pumpIncomingSms() async {
    if (!isAndroid || !repo.ready) return;
    final partner = settings.cachedPartner;
    if (partner == null) return; // keep them in the native inbox for later
    final items = await sms.peekInbox();
    if (items.isEmpty) return;
    final chatId = repo.chatIdWith(partner.uid);
    for (final it in items) {
      await local.addIfAbsent(ChatMessage(
        id: it.id,
        chatId: chatId,
        senderId: partner.uid,
        receiverId: repo.myUid,
        text: it.text,
        createdAt: it.ts,
        via: MsgVia.sms,
        status: MsgStatus.delivered,
      ));
    }
    await sms.ackInbox(items.map((e) => e.id).toList());
  }

  // --------------------------------------------------------------- outgoing

  Future<bool> _ensureSmsPermission() async {
    var status = await Permission.sms.status;
    if (!status.isGranted) status = await Permission.sms.request();
    return status.isGranted;
  }

  Future<SendOutcome> sendViaSms(ChatMessage msg) async {
    final sending = msg.copyWith(via: MsgVia.sms, status: MsgStatus.sending);
    await local.upsert(sending);
    final gateway = settings.gatewayNumber;
    if (gateway.isEmpty) {
      await local.upsert(sending.copyWith(status: MsgStatus.failed));
      return SendOutcome.noGateway;
    }
    if (!await _ensureSmsPermission()) {
      await local.upsert(sending.copyWith(status: MsgStatus.failed));
      return SendOutcome.noPermission;
    }
    final ok = await sms.send(
      gateway,
      SmsCodec.encode(id: msg.id, ts: msg.createdAt, text: msg.text),
    );
    await local.upsert(
        sending.copyWith(status: ok ? MsgStatus.sent : MsgStatus.failed));
    return ok ? SendOutcome.ok : SendOutcome.failed;
  }

  /// iOS: opens Messages with the tagged text prefilled; the user taps Send.
  Future<SendOutcome> sendViaComposer(ChatMessage msg) async {
    final sending = msg.copyWith(via: MsgVia.sms, status: MsgStatus.sending);
    await local.upsert(sending);
    final gateway = settings.gatewayNumber;
    if (gateway.isEmpty) {
      await local.upsert(sending.copyWith(status: MsgStatus.failed));
      return SendOutcome.noGateway;
    }
    final ok = await SmsComposer.open(
      number: gateway,
      body: SmsCodec.encode(id: msg.id, ts: msg.createdAt, text: msg.text),
    );
    await local.upsert(
        sending.copyWith(status: ok ? MsgStatus.sent : MsgStatus.failed));
    return ok ? SendOutcome.ok : SendOutcome.failed;
  }

  Future<void> sendViaInternet(ChatMessage msg) async {
    try {
      await repo.sendMessage(msg);
    } catch (e) {
      debugPrint('send failed: $e');
    }
  }

  /// Pushes local-only messages into the cloud history and drops local copies
  /// the cloud already has. Safe to call repeatedly (idempotent by id).
  Future<void> flushLocal() async {
    if (_flushing || !conn.online || !repo.ready) return;
    _flushing = true;
    try {
      final me = repo.myUid;
      for (final m in local.all) {
        try {
          if (m.senderId == me) {
            await repo.upsertFromSms(m);
            await local.remove(m.chatId, m.id);
          } else if (await repo.messageExists(m.chatId, m.id)) {
            await local.remove(m.chatId, m.id);
          }
        } catch (e) {
          debugPrint('flush stopped: $e');
          break;
        }
      }
    } finally {
      _flushing = false;
    }
  }
}
