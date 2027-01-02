import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/auth/presentation/providers/auth_provider.dart';
import 'package:travl/features/home/presentation/pages/home_page.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  testWidgets('redirects signed-out users to auth', (tester) async {
    await pumpApp(
      tester,
      const HomePage(),
      overrides: [
        ...defaultOverrides(authRepository: FakeAuthRepository()),
        authStateProvider.overrideWith((ref) => Stream.value(null)),
      ],
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('auth'), findsOneWidget);
  });

  testWidgets('auth permission-denied does not render a full-screen error',
      (tester) async {
    await pumpApp(
      tester,
      const HomePage(),
      overrides: [
        ...defaultOverrides(authRepository: FakeAuthRepository()),
        authStateProvider.overrideWith(
          (ref) => Stream.error(
            Exception(
              '[cloud_firestore/permission-denied] Missing or insufficient permissions.',
            ),
          ),
        ),
      ],
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('permission-denied'), findsNothing);
    expect(find.text('auth'), findsOneWidget);
  });

  testWidgets('shows a loader while auth is unresolved', (tester) async {
    await pumpApp(
      tester,
      const HomePage(),
      overrides: [
        ...defaultOverrides(authRepository: FakeAuthRepository()),
        authStateProvider.overrideWith(
          (ref) => const Stream.empty(),
        ),
      ],
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
