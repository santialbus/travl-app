import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/passport/data/passport_country_backfill.dart';

import '../helpers/fixtures.dart';

void main() {
  test('looks up missing codes sequentially with a 1s gap', () async {
    final lookups = <String>[];
    final writes = <Map<String, String>>[];
    final delays = <Duration>[];

    final backfill = PassportCountryBackfill(
      lookup: (destination) async {
        lookups.add(destination);
        if (destination.contains('Lisbon')) return 'pt';
        return 'es';
      },
      writeCountryCode: (tripId, countryCode) async {
        writes.add({tripId: countryCode});
      },
      delay: (duration) async {
        delays.add(duration);
      },
    );

    await backfill.run([
      testTrip(id: 't1', destination: 'Lisbon, Portugal'),
      testTrip(id: 't2', destination: 'Madrid, Spain'),
    ]);

    expect(lookups, ['Lisbon, Portugal', 'Madrid, Spain']);
    expect(delays, [const Duration(seconds: 1)]);
    expect(writes, [
      {'t1': 'PT'},
      {'t2': 'ES'},
    ]);
  });

  test('geocodes each trip only once and skips trips that already have a code',
      () async {
    var lookups = 0;
    final writes = <String, String>{};

    final backfill = PassportCountryBackfill(
      lookup: (destination) async {
        lookups++;
        return 'JP';
      },
      writeCountryCode: (tripId, countryCode) async {
        writes[tripId] = countryCode;
      },
      delay: (_) async {},
    );

    final trips = [
      testTrip(id: 'known', destination: 'Tokyo, Japan', countryCode: 'JP'),
      testTrip(id: 'missing', destination: 'Osaka, Japan'),
    ];

    await backfill.run(trips);
    await backfill.run(trips);

    expect(lookups, 1);
    expect(writes, {'missing': 'JP'});
  });

  test('writes only the countryCode value for each trip', () async {
    final writes = <Map<String, String>>[];

    final backfill = PassportCountryBackfill(
      lookup: (_) async => 'FR',
      writeCountryCode: (tripId, countryCode) async {
        writes.add({'tripId': tripId, 'countryCode': countryCode});
      },
      delay: (_) async {},
    );

    await backfill.run([
      testTrip(id: 'paris', destination: 'Paris, France'),
    ]);

    expect(writes, hasLength(1));
    expect(writes.single.keys, unorderedEquals(['tripId', 'countryCode']));
    expect(writes.single['countryCode'], 'FR');
  });

  test('persists an empty code when lookup finds nothing', () async {
    String? written;

    final backfill = PassportCountryBackfill(
      lookup: (_) async => null,
      writeCountryCode: (tripId, countryCode) async {
        written = countryCode;
      },
      delay: (_) async {},
    );

    await backfill.run([
      testTrip(id: 'unknown', destination: 'Somewhere'),
    ]);

    expect(written, '');
  });
}
