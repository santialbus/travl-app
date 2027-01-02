import 'dart:convert';
import 'dart:math';

/// Cryptographically random, URL-safe share identifiers.
class ShareId {
  ShareId._();

  static const int minLength = 22;
  static final _urlSafe = RegExp(r'^[A-Za-z0-9_-]+$');

  /// 16 random bytes encoded as unpadded base64url → 22 characters.
  static String generate([Random? random]) {
    final rng = random ?? Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  static bool isValid(String value) {
    return value.length >= minLength && _urlSafe.hasMatch(value);
  }
}
