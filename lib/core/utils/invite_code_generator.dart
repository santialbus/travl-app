import 'dart:math';
import '../constants/app_constants.dart';

class InviteCodeGenerator {
  InviteCodeGenerator._();

  static const String _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final Random _random = Random();

  /// Generates a unique invite code like "TRVL-8K2M9Q"
  static String generate() {
    final code = List.generate(
      AppConstants.inviteCodeLength,
      (index) => _chars[_random.nextInt(_chars.length)],
    ).join();

    return '${AppConstants.inviteCodePrefix}$code';
  }

  /// Validates invite code format after canonical normalization.
  static bool isValid(String code) {
    final normalized = normalize(code);
    if (!normalized.startsWith(AppConstants.inviteCodePrefix)) {
      return false;
    }

    final codeWithoutPrefix =
        normalized.substring(AppConstants.inviteCodePrefix.length);

    if (codeWithoutPrefix.length != AppConstants.inviteCodeLength) {
      return false;
    }

    return RegExp(r'^[A-Z0-9]+$').hasMatch(codeWithoutPrefix);
  }

  /// Canonical invite code: uppercase, no whitespace, single `TRVL-` prefix.
  static String normalize(String input) {
    var value = input.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    const prefix = AppConstants.inviteCodePrefix;

    while (value.startsWith(prefix)) {
      value = value.substring(prefix.length);
    }

    if (value.isEmpty) {
      return prefix;
    }

    return '$prefix$value';
  }

  /// Formats live input so users can type or paste either the suffix or the
  /// full `TRVL-XXXXXX` code without duplicating the prefix.
  static String format(String input) {
    final compact = input.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (compact.isEmpty) {
      return '';
    }

    const prefix = AppConstants.inviteCodePrefix;
    if (prefix.startsWith(compact)) {
      return compact;
    }

    return normalize(compact);
  }
}
