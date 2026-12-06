import 'package:flutter_test/flutter_test.dart';
import 'package:mochi_chat/bridge/sms_codec.dart';
import 'package:mochi_chat/core/phone.dart';

void main() {
  test('SMS codec round trip keeps pipes, newlines and Burmese text', () {
    const text = 'မင်္ဂလာပါ | hello\nline2';
    final ts = DateTime.fromMillisecondsSinceEpoch(1765000000000);
    final body = SmsCodec.encode(id: 'ab12cd34', ts: ts, text: text);
    expect(body.startsWith('#APPMSG#ab12cd34|'), isTrue);
    final d = SmsCodec.decode(body)!;
    expect(d.id, 'ab12cd34');
    expect(d.text, text);
    expect(d.ts.millisecondsSinceEpoch, 1765000000000);
  });

  test('ordinary SMS is ignored', () {
    expect(SmsCodec.decode('Your code is 1234'), isNull);
    expect(SmsCodec.decode('#APPMSG#bad'), isNull);
  });

  test('phone normalisation', () {
    expect(normalizePhone('09 123-456 789'), '+959123456789');
    expect(normalizePhone('00959123456789'), '+959123456789');
    expect(isValidPhone('+959123456789'), isTrue);
    expect(isValidPhone('0912'), isFalse);
  });
}
