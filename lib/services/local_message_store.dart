import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Messages that live only on this phone for now:
///  * outgoing messages sent over SMS / composer while offline
///  * incoming bridge SMS captured natively while offline
/// They are merged into the chat by id, and pushed to / replaced by the cloud
/// copy as soon as the Internet is back.
class LocalMessageStore extends ChangeNotifier {
  LocalMessageStore._(this._p, this._data);

  static const String _key = 'local_messages_v1';
  static const int _maxPerChat = 500;

  final SharedPreferences _p;
  final Map<String, List<ChatMessage>> _data;

  static Future<LocalMessageStore> load(SharedPreferences p) async {
    final data = <String, List<ChatMessage>>{};
    final raw = p.getString(_key);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        for (final e in list) {
          final m = ChatMessage.fromJson(e as Map<String, dynamic>);
          data.putIfAbsent(m.chatId, () => []).add(m);
        }
      } catch (e) {
        debugPrint('local store corrupt, ignoring: $e');
      }
    }
    return LocalMessageStore._(p, data);
  }

  List<ChatMessage> forChat(String chatId) {
    final list = [...(_data[chatId] ?? const <ChatMessage>[])];
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  List<ChatMessage> get all =>
      _data.values.expand((e) => e).toList(growable: false);

  bool contains(String id) => all.any((m) => m.id == id);

  Future<void> upsert(ChatMessage m) async {
    final list = _data.putIfAbsent(m.chatId, () => []);
    final i = list.indexWhere((e) => e.id == m.id);
    if (i >= 0) {
      list[i] = m;
    } else {
      list.add(m);
      if (list.length > _maxPerChat) list.removeAt(0);
    }
    await _save();
  }

  /// Adds [m] unless a message with the same id is already stored.
  Future<void> addIfAbsent(ChatMessage m) async {
    if (contains(m.id)) return;
    await upsert(m);
  }

  Future<void> remove(String chatId, String id) async {
    final list = _data[chatId];
    if (list == null) return;
    list.removeWhere((e) => e.id == id);
    if (list.isEmpty) _data.remove(chatId);
    await _save();
  }

  Future<void> _save() async {
    await _p.setString(
        _key, jsonEncode(all.map((m) => m.toJson()).toList(growable: false)));
    notifyListeners();
  }
}
