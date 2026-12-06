import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// How the app picks a delivery route.
enum BridgeMode { auto, forceSms, forceInternet }

/// Persistent user settings (SharedPreferences).
class AppSettings extends ChangeNotifier {
  AppSettings(this._p);
  final SharedPreferences _p;

  String get name => _p.getString('name') ?? '';
  String get myPhone => _p.getString('myPhone') ?? '';
  String get partnerPhone => _p.getString('partnerPhone') ?? '';

  /// Phone number of the SMS gateway (Twilio number or relay phone).
  String get gatewayNumber => _p.getString('gateway') ?? '';
  bool get introSeen => _p.getBool('introSeen') ?? false;
  bool get setupDone => _p.getBool('setupDone') ?? false;
  bool get mochiKeyboard => _p.getBool('mochiKb') ?? true;
  bool get musicOn => _p.getBool('musicOn') ?? true;
  BridgeMode get mode {
    final i = _p.getInt('mode') ?? 0;
    return BridgeMode.values[i.clamp(0, BridgeMode.values.length - 1)];
  }

  /// Last known partner profile (needed to map incoming SMS while offline).
  Partner? get cachedPartner {
    final raw = _p.getString('partner');
    if (raw == null) return null;
    try {
      return Partner.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> update({
    String? name,
    String? myPhone,
    String? partnerPhone,
    String? gatewayNumber,
    bool? introSeen,
    bool? setupDone,
    bool? mochiKeyboard,
    bool? musicOn,
    BridgeMode? mode,
  }) async {
    if (name != null) await _p.setString('name', name);
    if (myPhone != null) await _p.setString('myPhone', myPhone);
    if (partnerPhone != null) await _p.setString('partnerPhone', partnerPhone);
    if (gatewayNumber != null) await _p.setString('gateway', gatewayNumber);
    if (introSeen != null) await _p.setBool('introSeen', introSeen);
    if (setupDone != null) await _p.setBool('setupDone', setupDone);
    if (mochiKeyboard != null) await _p.setBool('mochiKb', mochiKeyboard);
    if (musicOn != null) await _p.setBool('musicOn', musicOn);
    if (mode != null) await _p.setInt('mode', mode.index);
    notifyListeners();
  }

  Future<void> cachePartner(Partner p) async {
    final next = p.encode();
    if (_p.getString('partner') == next) return;
    await _p.setString('partner', next);
  }
}
