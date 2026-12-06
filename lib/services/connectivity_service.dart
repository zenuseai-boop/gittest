import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Real "can I reach the Internet" detector.
///
/// `connectivity_plus` only reports the *interface* (Wi-Fi/mobile). A Wi-Fi
/// without uplink would still look "online", so every change (and a periodic
/// timer) is verified with a DNS lookup + TCP connect to Firestore.
class ConnectivityService extends ChangeNotifier {
  bool _online = true;
  bool get online => _online;

  StreamSubscription<dynamic>? _sub;
  Timer? _timer;
  bool _checking = false;

  Future<void> start() async {
    await check();
    _sub = Connectivity().onConnectivityChanged.listen((_) => check());
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => check());
  }

  Future<void> check() async {
    if (_checking) return;
    _checking = true;
    var ok = false;
    try {
      final addrs = await InternetAddress.lookup('firestore.googleapis.com')
          .timeout(const Duration(seconds: 3));
      if (addrs.isNotEmpty) {
        final s = await Socket.connect(addrs.first, 443,
            timeout: const Duration(seconds: 3));
        s.destroy();
        ok = true;
      }
    } catch (_) {
      ok = false;
    }
    _checking = false;
    if (ok != _online) {
      _online = ok;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }
}
