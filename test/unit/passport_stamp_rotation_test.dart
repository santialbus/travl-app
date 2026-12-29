import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/utils/country_flags.dart';

void main() {
  test('stamp rotation is deterministic for the same country code', () {
    expect(stampRotationRadians('IT'), stampRotationRadians('it'));
    expect(stampRotationRadians('JP'), stampRotationRadians('JP'));
    expect(stampRotationRadians('FR'), stampRotationRadians('fr'));
  });

  test('every stamp rotation is a visible tilt of 6 to 8 degrees', () {
    const codes = ['IT', 'JP', 'IS', 'AR', 'FR', 'ES', 'GR', 'GD', 'PT', 'ZZ'];
    final signs = <int>{};
    for (final code in codes) {
      final radians = stampRotationRadians(code);
      final degrees = radians * 180 / math.pi;
      expect(
        degrees.abs(),
        greaterThanOrEqualTo(6),
        reason: '$code should be visibly rotated',
      );
      expect(
        degrees.abs(),
        lessThanOrEqualTo(8),
        reason: '$code tilt should stay in the original range',
      );
      signs.add(degrees.isNegative ? -1 : 1);
    }
    expect(signs, containsAll([-1, 1]));
  });
}
