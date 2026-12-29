import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/passport/domain/passport_stamp_builder.dart';

import '../helpers/fixtures.dart';

void main() {
  final now = DateTime(2026, 6, 15);

  test('groups visits by country and keeps the first city and date', () {
    final stamps = derivePassportStamps(
      [
        testTrip(
          id: 'pt-2',
          destination: 'Porto, Portugal',
          countryCode: 'PT',
          startDate: DateTime(2026, 5, 10),
          endDate: DateTime(2026, 5, 14),
        ),
        testTrip(
          id: 'pt-1',
          destination: 'Lisbon, Portugal',
          countryCode: 'pt',
          startDate: DateTime(2026, 3, 2),
          endDate: DateTime(2026, 3, 8),
        ),
        testTrip(
          id: 'es-1',
          destination: 'Madrid, Spain',
          countryCode: 'ES',
          startDate: DateTime(2026, 4, 1),
          endDate: DateTime(2026, 4, 4),
        ),
      ],
      now: now,
    );

    expect(stamps, hasLength(2));
    expect(stamps.first.countryCode, 'PT');
    expect(stamps.first.city, 'Lisbon');
    expect(stamps.first.countryName, 'Portugal');
    expect(stamps.first.firstVisitDate, DateTime(2026, 3, 2));
    expect(stamps.first.visitCount, 2);
    expect(stamps.last.countryCode, 'ES');
    expect(stamps.last.visitCount, 1);
  });

  test('excludes trips that have not started yet', () {
    final stamps = derivePassportStamps(
      [
        testTrip(
          id: 'past',
          destination: 'Rome, Italy',
          countryCode: 'IT',
          startDate: DateTime(2026, 6, 15),
          endDate: DateTime(2026, 6, 20),
        ),
        testTrip(
          id: 'future',
          destination: 'Paris, France',
          countryCode: 'FR',
          startDate: DateTime(2026, 6, 16),
          endDate: DateTime(2026, 6, 22),
        ),
      ],
      now: now,
    );

    expect(stamps, hasLength(1));
    expect(stamps.single.countryCode, 'IT');
  });

  test('ignores trips with a missing or invalid countryCode', () {
    final stamps = derivePassportStamps(
      [
        testTrip(
          id: 'missing',
          destination: 'Lisbon, Portugal',
          startDate: DateTime(2026, 1, 1),
        ),
        testTrip(
          id: 'empty',
          destination: 'Berlin, Germany',
          countryCode: '',
          startDate: DateTime(2026, 1, 2),
        ),
        testTrip(
          id: 'bad',
          destination: 'Tokyo, Japan',
          countryCode: 'JPN',
          startDate: DateTime(2026, 1, 3),
        ),
        testTrip(
          id: 'ok',
          destination: 'Osaka, Japan',
          countryCode: 'JP',
          startDate: DateTime(2026, 1, 4),
        ),
      ],
      now: now,
    );

    expect(stamps, hasLength(1));
    expect(stamps.single.countryCode, 'JP');
    expect(stamps.single.city, 'Osaka');
  });

  test('paginates stamps four per page', () {
    final stamps = derivePassportStamps(
      [
        for (var i = 0; i < 5; i++)
          testTrip(
            id: 'trip-$i',
            destination: 'City $i, Country $i',
            countryCode: String.fromCharCodes([65 + i, 65 + i]),
            startDate: DateTime(2026, 1, i + 1),
          ),
      ],
      now: now,
    );

    final pages = paginatePassportStamps(stamps);
    expect(pages, hasLength(2));
    expect(pages.first, hasLength(4));
    expect(pages.last, hasLength(1));
  });
}
