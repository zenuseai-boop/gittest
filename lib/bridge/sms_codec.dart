import '../core/constants.dart';

class SmsPayload {
  const SmsPayload({required this.id, required this.ts, required this.text});
  final String id;
  final DateTime ts;
  final String text;
}

/// `#APPMSG#<id>|<ts36>|<text>` - see [kMsgTag].
class SmsCodec {
  SmsCodec._();

  static final RegExp _re =
      RegExp(r'^#APPMSG#([a-z0-9]{6,12})\|([a-z0-9]{1,10})\|([\s\S]*)$');

  static String encode({
    required String id,
    required DateTime ts,
    required String text,
  }) {
    final secs = (ts.millisecondsSinceEpoch ~/ 1000).toRadixString(36);
    return '$kMsgTag$id|$secs|$text';
  }

  /// Returns null when [body] is not a bridge message.
  static SmsPayload? decode(String body) {
    final m = _re.firstMatch(body.trimLeft());
    if (m == null) return null;
    final secs = int.tryParse(m.group(2)!, radix: 36);
    if (secs == null) return null;
    return SmsPayload(
      id: m.group(1)!,
      ts: DateTime.fromMillisecondsSinceEpoch(secs * 1000),
      text: m.group(3)!,
    );
  }
}
