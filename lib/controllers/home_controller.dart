import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/app_services.dart';

/// Feeds the chat list: partners joined with their chat documents (and with
/// messages that so far only exist locally, e.g. received over SMS).
class HomeController extends ChangeNotifier {
  HomeController(this.s) {
    s.settings.addListener(_onSettings);
    s.local.addListener(notifyListeners);
    _subscribePartners();
    _metaSub = s.repo.watchChatMetas().listen((m) {
      _metas = m;
      notifyListeners();
    }, onError: (Object e) => debugPrint('metas error: $e'));
  }

  final AppServices s;

  List<Partner> _partners = const [];
  List<ChatMeta> _metas = const [];
  StreamSubscription<List<Partner>>? _partnerSub;
  StreamSubscription<List<ChatMeta>>? _metaSub;
  String _phonesKey = '\u0000';

  List<Partner> get partners => _partners;

  /// A partner phone is configured but that person has not registered yet.
  bool get waitingForPartner =>
      !s.repo.isDemo && s.settings.partnerPhone.isNotEmpty && _partners.isEmpty;

  void _onSettings() => _subscribePartners();

  void _subscribePartners() {
    final phones = s.repo.isDemo
        ? <String>[]
        : <String>[if (s.settings.partnerPhone.isNotEmpty) s.settings.partnerPhone];
    final key = phones.join(',');
    if (key == _phonesKey) return;
    _phonesKey = key;
    _partnerSub?.cancel();
    _partnerSub = s.repo.watchPartners(phones).listen((p) {
      _partners = p;
      if (!s.repo.isDemo && p.isNotEmpty) {
        s.settings.cachePartner(p.first);
        s.sms.setPartnerName(p.first.name);
      }
      notifyListeners();
    }, onError: (Object e) => debugPrint('partners error: $e'));
  }

  List<Conversation> get conversations {
    final out = <Conversation>[];
    for (final p in _partners) {
      final chatId = s.repo.chatIdWith(p.uid);
      ChatMeta? meta;
      for (final m in _metas) {
        if (m.chatId == chatId) meta = m;
      }
      var text = meta?.lastText ?? '';
      var at = meta?.lastAt;
      final unread = meta?.unread ?? 0;
      final localMsgs = s.local.forChat(chatId);
      if (localMsgs.isNotEmpty) {
        final last = localMsgs.last;
        if (at == null || last.createdAt.isAfter(at)) {
          text = last.text;
          at = last.createdAt;
        }
      }
      out.add(Conversation(
        chatId: chatId,
        partner: p,
        lastText: text,
        lastAt: at,
        unread: unread,
      ));
    }
    out.sort((a, b) {
      final x = a.lastAt, y = b.lastAt;
      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;
      return y.compareTo(x);
    });
    return out;
  }

  @override
  void dispose() {
    s.settings.removeListener(_onSettings);
    s.local.removeListener(notifyListeners);
    _partnerSub?.cancel();
    _metaSub?.cancel();
    super.dispose();
  }
}
