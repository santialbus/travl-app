import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/home/presentation/widgets/map/empty_map.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('the empty card can be closed to see the map', (tester) async {
    await pumpApp(
      tester,
      const Scaffold(body: EmptyMap()),
      overrides: defaultOverrides(),
    );

    final button = find.text(AppStrings.get('view_map', 'en'));
    expect(button, findsOneWidget);

    await tester.tap(button);
    await tester.pump();

    expect(button, findsNothing);
  });
}
