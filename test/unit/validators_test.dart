import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/utils/validators.dart';

void main() {
  group('email', () {
    test('rejects empty and whitespace-only values', () {
      expect(Validators.email(null), 'Email is required');
      expect(Validators.email(''), 'Email is required');
      expect(Validators.email('   '), 'Email is required');
    });

    test('accepts common and long-TLD addresses', () {
      expect(Validators.email('ada@travl.app'), isNull);
      expect(Validators.email('  ada@travl.travel '), isNull);
      expect(Validators.email('name+tag@sub.domain.technology'), isNull);
    });

    test('rejects malformed addresses', () {
      expect(Validators.email('ada'), 'Enter a valid email');
      expect(Validators.email('ada@'), 'Enter a valid email');
      expect(Validators.email('@travl.app'), 'Enter a valid email');
      expect(Validators.email('ada@travl'), 'Enter a valid email');
      expect(Validators.email('ada travl.app'), 'Enter a valid email');
    });

    test('uses custom messages', () {
      expect(
        Validators.email('', requiredMessage: 'need email'),
        'need email',
      );
      expect(
        Validators.email('nope', invalidMessage: 'bad email'),
        'bad email',
      );
    });
  });

  group('required / password', () {
    test('rejects empty passwords and names', () {
      expect(Validators.required(null, 'Password'), 'Password is required');
      expect(Validators.required('', 'Password'), 'Password is required');
      expect(Validators.required('   ', 'Password'), 'Password is required');
    });

    test('accepts a non-empty password', () {
      expect(Validators.required('secret', 'Password'), isNull);
    });

    test('uses a custom required message', () {
      expect(
        Validators.required('', 'Password', requiredMessage: 'Enter password'),
        'Enter password',
      );
    });
  });

  group('tripName', () {
    test('rejects empty values', () {
      expect(Validators.tripName(null), 'Trip name is required');
      expect(Validators.tripName('   '), 'Trip name is required');
    });

    test('accepts names up to 50 characters', () {
      expect(Validators.tripName('Lisbon'), isNull);
      expect(Validators.tripName('a' * 50), isNull);
    });

    test('rejects names longer than 50 characters', () {
      expect(
        Validators.tripName('a' * 51),
        'Trip name must be less than 50 characters',
      );
    });

    test('uses custom localized messages', () {
      expect(
        Validators.tripName('', requiredMessage: 'Nombre obligatorio'),
        'Nombre obligatorio',
      );
      expect(
        Validators.tripName('a' * 51, tooLongMessage: 'Demasiado largo'),
        'Demasiado largo',
      );
    });
  });

  group('destination', () {
    test('rejects empty values', () {
      expect(Validators.destination(null), 'Destination is required');
      expect(Validators.destination(''), 'Destination is required');
    });

    test('accepts destinations up to 100 characters', () {
      expect(Validators.destination('Kyoto'), isNull);
      expect(Validators.destination('d' * 100), isNull);
    });

    test('rejects destinations longer than 100 characters', () {
      expect(
        Validators.destination('d' * 101),
        'Destination must be less than 100 characters',
      );
    });
  });

  group('dateRange', () {
    test('requires both dates', () {
      expect(Validators.dateRange(null, DateTime(2026, 1, 2)), isNotNull);
      expect(Validators.dateRange(DateTime(2026, 1, 1), null), isNotNull);
    });

    test('rejects an end date before the start date', () {
      expect(
        Validators.dateRange(DateTime(2026, 6, 10), DateTime(2026, 6, 1)),
        'End date must be after start date',
      );
    });

    test('accepts a same-day or forward range', () {
      expect(
        Validators.dateRange(DateTime(2026, 6, 1), DateTime(2026, 6, 1)),
        isNull,
      );
      expect(
        Validators.dateRange(DateTime(2026, 6, 1), DateTime(2026, 6, 8)),
        isNull,
      );
    });
  });

  group('amount', () {
    test('rejects empty, non numeric, zero and negative values', () {
      expect(Validators.amount(null), 'Amount is required');
      expect(Validators.amount(''), 'Amount is required');
      expect(Validators.amount('abc'), 'Enter a valid amount');
      expect(Validators.amount('0'), 'Enter a valid amount');
      expect(Validators.amount('-3'), 'Enter a valid amount');
    });

    test('accepts positive integers and decimals', () {
      expect(Validators.amount('12'), isNull);
      expect(Validators.amount(' 12.50 '), isNull);
      expect(Validators.amount('0.01'), isNull);
    });
  });
}
