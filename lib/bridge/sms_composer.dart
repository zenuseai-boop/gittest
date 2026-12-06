import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// iOS offline fallback: opens the system Messages composer with the
/// recipient (SMS gateway) and the tagged body already filled in, so the user
/// only has to press Send. iOS does not allow sending SMS in the background.
class SmsComposer {
  SmsComposer._();

  static Uri buildUri({required String number, required String body}) {
    final sep = Platform.isIOS ? '&' : '?';
    return Uri.parse('sms:$number${sep}body=${Uri.encodeComponent(body)}');
  }

  static Future<bool> open({required String number, required String body}) async {
    try {
      return await launchUrl(buildUri(number: number, body: body));
    } catch (e) {
      debugPrint('SMS composer failed: $e');
      return false;
    }
  }
}
