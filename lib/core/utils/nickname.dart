/// Nickname rules, normalization, login routing, and email-prefix backfill.
class Nickname {
  Nickname._();

  static const int minLength = 3;
  static const int maxLength = 20;
  static const String padChar = '0';
  static const String fallbackBase = 'user';

  static const Set<String> reserved = {
    'admin',
    'administrator',
    'travl',
    'support',
    'help',
    'helpdesk',
    'root',
    'system',
    'official',
    'moderator',
    'mod',
    'staff',
    'team',
    'security',
    'abuse',
    'null',
    'undefined',
    'me',
    'you',
    'user',
    'users',
    'nickname',
    'usernames',
    'api',
    'www',
    'mail',
  };

  static final RegExp _allowedChars = RegExp(r'^[a-z0-9_.]+$');
  static final RegExp _invalidChars = RegExp(r'[^a-z0-9_.]');
  static final RegExp _consecutiveDots = RegExp(r'\.{2,}');
  static final RegExp _edgeDots = RegExp(r'^\.+|\.+$');

  /// Lowercase and trim. Does not strip invalid characters.
  static String normalize(String? value) => (value ?? '').trim().toLowerCase();

  static bool isReserved(String nick) => reserved.contains(normalize(nick));

  /// Returns a machine-readable error code, or null when [value] is valid.
  ///
  /// Codes: `required`, `too_short`, `too_long`, `invalid_chars`,
  /// `edge_dot`, `consecutive_dots`, `reserved`.
  static String? validate(String? value) {
    final nick = normalize(value);
    if (nick.isEmpty) return 'required';
    if (nick.length < minLength) return 'too_short';
    if (nick.length > maxLength) return 'too_long';
    if (!_allowedChars.hasMatch(nick)) return 'invalid_chars';
    if (nick.startsWith('.') || nick.endsWith('.')) return 'edge_dot';
    if (nick.contains('..')) return 'consecutive_dots';
    if (reserved.contains(nick)) return 'reserved';
    return null;
  }

  static bool isValid(String? value) => validate(value) == null;

  /// Sanitize the local part of an email into a nickname candidate.
  static String sanitizeEmailPrefix(String email) {
    final at = email.indexOf('@');
    final prefix = (at >= 0 ? email.substring(0, at) : email).toLowerCase();
    var cleaned = prefix.replaceAll(_invalidChars, '');
    cleaned = cleaned.replaceAll(_consecutiveDots, '.');
    cleaned = cleaned.replaceAll(_edgeDots, '');
    cleaned = _fitLength(cleaned);
    if (validate(cleaned) == 'reserved' || cleaned.isEmpty) {
      cleaned = fallbackBase;
    }
    if (cleaned.length < minLength) {
      cleaned = cleaned.padRight(minLength, padChar);
    }
    return cleaned;
  }

  /// `juan` stays `juan`; collisions become `juan2`, `juan3`, …
  static String candidateAt(String base, int attempt) {
    final sanitized = _fitLength(_sanitizeFragment(base));
    final stemBase =
        sanitized.length < minLength ? sanitized.padRight(minLength, padChar) : sanitized;

    if (attempt <= 0) {
      if (validate(stemBase) == null) return stemBase;
      return candidateAt(stemBase, 1);
    }

    final suffix = '${attempt + 1}';
    var stem = stemBase;
    final maxStem = maxLength - suffix.length;
    if (stem.length > maxStem) {
      stem = stem.substring(0, maxStem);
    }
    stem = stem.replaceAll(_edgeDots, '');
    if (stem.isEmpty) stem = 'u';
    var candidate = '$stem$suffix';
    if (candidate.length < minLength) {
      candidate = candidate.padRight(minLength, padChar);
    }
    if (validate(candidate) != null) {
      return candidateAt(fallbackBase, attempt);
    }
    return candidate;
  }

  /// Walk `base`, `base2`, `base3`, … until [isTaken] is false.
  static Future<String> allocate({
    required String base,
    required Future<bool> Function(String nick) isTaken,
    int maxAttempts = 1000,
  }) async {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final candidate = candidateAt(base, attempt);
      if (validate(candidate) != null) continue;
      if (!await isTaken(candidate)) return candidate;
    }
    throw StateError('Could not allocate a nickname for "$base"');
  }

  static String _sanitizeFragment(String value) {
    var cleaned = value.toLowerCase().replaceAll(_invalidChars, '');
    cleaned = cleaned.replaceAll(_consecutiveDots, '.');
    cleaned = cleaned.replaceAll(_edgeDots, '');
    return cleaned;
  }

  static String _fitLength(String value) {
    var cleaned = value;
    if (cleaned.length > maxLength) {
      cleaned = cleaned.substring(0, maxLength);
      cleaned = cleaned.replaceAll(_edgeDots, '');
    }
    return cleaned;
  }
}

enum LoginIdentifierKind { email, nickname }

class LoginIdentifier {
  final LoginIdentifierKind kind;
  final String value;

  const LoginIdentifier._(this.kind, this.value);

  bool get isEmail => kind == LoginIdentifierKind.email;
  bool get isNickname => kind == LoginIdentifierKind.nickname;

  /// If the input contains `@`, treat it as an email; otherwise as a nick.
  factory LoginIdentifier.parse(String input) {
    final trimmed = input.trim();
    if (trimmed.contains('@')) {
      return LoginIdentifier._(LoginIdentifierKind.email, trimmed);
    }
    return LoginIdentifier._(
      LoginIdentifierKind.nickname,
      Nickname.normalize(trimmed),
    );
  }
}
