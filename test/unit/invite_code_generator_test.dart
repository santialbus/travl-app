import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/constants/app_constants.dart';
import 'package:travl/core/utils/invite_code_generator.dart';

void main() {
  const allowed = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  group('generate', () {
    test('uses the TRVL prefix and the configured length', () {
      final code = InviteCodeGenerator.generate();

      expect(code.startsWith(AppConstants.inviteCodePrefix), isTrue);
      expect(
        code.substring(AppConstants.inviteCodePrefix.length).length,
        AppConstants.inviteCodeLength,
      );
    });

    test('only uses unambiguous characters', () {
      for (var i = 0; i < 40; i++) {
        final body = InviteCodeGenerator.generate()
            .substring(AppConstants.inviteCodePrefix.length);
        expect(body.split('').every(allowed.contains), isTrue);
        expect(body.contains('I'), isFalse);
        expect(body.contains('O'), isFalse);
        expect(body.contains('0'), isFalse);
        expect(body.contains('1'), isFalse);
      }
    });

    test('generated codes pass validation', () {
      expect(InviteCodeGenerator.isValid(InviteCodeGenerator.generate()), isTrue);
    });
  });

  group('isValid', () {
    test('accepts a well-formed uppercase code', () {
      expect(InviteCodeGenerator.isValid('TRVL-8K2M9Q'), isTrue);
    });

    test('accepts characters that generation avoids but the regex allows', () {
      expect(InviteCodeGenerator.isValid('TRVL-IO01AZ'), isTrue);
    });

    test('accepts suffix-only, lowercase and padded codes after normalization',
        () {
      expect(InviteCodeGenerator.isValid('8K2M9Q'), isTrue);
      expect(InviteCodeGenerator.isValid('TRVL-8k2m9q'), isTrue);
      expect(InviteCodeGenerator.isValid('trvl-8K2M9Q'), isTrue);
      expect(InviteCodeGenerator.isValid('  trvl-8k2m9q  '), isTrue);
    });

    test('rejects wrong length and invalid characters', () {
      expect(InviteCodeGenerator.isValid('TRVL-8K2M9'), isFalse);
      expect(InviteCodeGenerator.isValid('TRVL-8K2M9QX'), isFalse);
      expect(InviteCodeGenerator.isValid(''), isFalse);
      expect(InviteCodeGenerator.isValid('TRVL-8K2M9!'), isFalse);
    });
  });

  group('format', () {
    test('uppercases, trims and adds the prefix when missing', () {
      expect(InviteCodeGenerator.format('  8k2m9q '), 'TRVL-8K2M9Q');
    });

    test('keeps an existing prefix after uppercasing', () {
      expect(InviteCodeGenerator.format('trvl-8k2m9q'), 'TRVL-8K2M9Q');
    });

    test('does not treat a prefix without hyphen as already prefixed', () {
      expect(InviteCodeGenerator.format('TRVL8K2M9Q'), 'TRVL-TRVL8K2M9Q');
    });

    test('normalizes a lowercase QR payload into a valid invite code', () {
      final formatted = InviteCodeGenerator.format('trvl-8k2m9q');
      expect(formatted, 'TRVL-8K2M9Q');
      expect(InviteCodeGenerator.isValid(formatted), isTrue);
    });

    test('does not duplicate the prefix when the full code is typed', () {
      var value = '';
      for (final char in 'TRVL-8K2M9Q'.split('')) {
        value = InviteCodeGenerator.format('$value$char');
      }
      expect(value, 'TRVL-8K2M9Q');
    });

    test('collapses a duplicated prefix from paste or autofill', () {
      expect(
        InviteCodeGenerator.format('TRVL-TRVL-8K2M9Q'),
        'TRVL-8K2M9Q',
      );
      expect(
        InviteCodeGenerator.normalize('  trvl-trvl-8k2m9q '),
        'TRVL-8K2M9Q',
      );
    });
  });
}
