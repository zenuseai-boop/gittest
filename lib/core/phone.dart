import 'constants.dart';

/// Normalises user input into E.164 (`+959...`). Returns the cleaned string
/// even when it is not valid; use [isValidPhone] to check.
String normalizePhone(String raw) {
  var s = raw.trim().replaceAll(RegExp(r'[\s\-().]'), '');
  if (s.isEmpty) return s;
  if (s.startsWith('00')) {
    s = '+${s.substring(2)}';
  } else if (s.startsWith('0')) {
    s = '$kDefaultCountryCode${s.substring(1)}';
  } else if (!s.startsWith('+')) {
    s = '+$s';
  }
  return s;
}

bool isValidPhone(String e164) => RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(e164);
