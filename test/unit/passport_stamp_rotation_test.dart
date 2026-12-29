import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/utils/country_flags.dart';

void main() {
  test('stamp rotation is deterministic for the same country code', () {
    expect(stampRotationRadians('IT'), stampRotationRadians('it'));
    expect(stampRotationRadians('JP'), stampRotationRadians('JP'));
    expect(stampRotationRadians('FR'), stampRotationRadians('fr'));
  });

  test('every stamp rotation is a slight non-zero tilt', () {
    const codes = ['IT', 'JP', 'IS', 'AR', 'FR', 'ES', 'GR', 'GD', 'PT', 'ZZ'];
    for (final code in codes) {
      final radians = stampRotationRadians(code);
      final degrees = radians * 180 / math.pi;
      expect(degrees.abs(), greaterThan(0), reason: '$code should be rotated');
      expect(degrees.abs(), lessThanOrEqualTo(8), reason: '$code tilt is slight');
    }
  });
}
