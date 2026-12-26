import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/core/theme/app_colors.dart';
import 'package:travl/core/theme/app_theme.dart';
import 'package:travl/core/widgets/responsive_body.dart';
import 'package:travl/features/auth/presentation/pages/auth_page.dart';
import 'package:travl/features/auth/presentation/widgets/password_reset_dialog.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  testWidgets('auth page stays within max width on desktop without overflow',
      (tester) async {
    await pumpApp(
      tester,
      const AuthPage(),
      size: const Size(1280, 800),
      overrides: defaultOverrides(
        authRepository: FakeAuthRepository(),
      ),
    );

    expect(tester.takeException(), isNull);

    final logo = tester.widget<Image>(find.byKey(const Key('auth-logo')));
    expect(logo.width, inInclusiveRange(96, 120));
    expect(logo.height, inInclusiveRange(96, 120));

    final responsive =
        tester.widget<ResponsiveBody>(find.byType(ResponsiveBody));
    expect(responsive.maxWidth, AppBreakpoints.authMaxWidth);

    final formBox = tester.getSize(find.byType(TextFormField).first);
    expect(formBox.width, lessThanOrEqualTo(AppBreakpoints.authMaxWidth));
  });

  testWidgets('auth page fits a narrow phone and can scroll', (tester) async {
    await pumpApp(
      tester,
      const AuthPage(),
      size: const Size(360, 640),
      overrides: defaultOverrides(
        authRepository: FakeAuthRepository(),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);

    final logo = tester.widget<Image>(find.byKey(const Key('auth-logo')));
    expect(logo.width, inInclusiveRange(96, 120));

    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -200));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.get('sign_in', 'en')), findsOneWidget);
  });

  testWidgets('reset password dialog uses the dark surface and stays compact',
      (tester) async {
    await pumpApp(
      tester,
      const AuthPage(),
      size: const Size(360, 640),
      themeMode: ThemeMode.light,
      overrides: defaultOverrides(
        authRepository: FakeAuthRepository(),
      ),
    );

    await tester.tap(find.text(AppStrings.get('auth_forgot_password', 'en')));
    await tester.pumpAndSettle();

    expect(find.byType(PasswordResetDialog), findsOneWidget);
    expect(tester.takeException(), isNull);

    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.backgroundColor, AppTheme.darkTheme.colorScheme.surface);
    expect(dialog.backgroundColor, isNot(Colors.white));
    expect(dialog.insetPadding?.horizontal, greaterThan(0));

    final dialogContent = tester.getSize(
      find
          .descendant(
            of: find.byType(Dialog),
            matching: find.byType(ConstrainedBox),
          )
          .first,
    );
    expect(dialogContent.width, lessThanOrEqualTo(360 - 32));
    expect(
      dialogContent.width,
      lessThanOrEqualTo(AppBreakpoints.dialogMaxWidth),
    );

    final title = tester.widget<Text>(
      find.text(AppStrings.get('auth_reset_password_title', 'en')),
    );
    expect(title.style?.color, isNot(AppColors.textPrimaryLight));
  });

  testWidgets('reset password dialog follows the light theme', (tester) async {
    await pumpApp(
      tester,
      const Scaffold(
        body: PasswordResetDialog(initialEmail: 'ada@travl.app'),
      ),
      size: const Size(1280, 800),
      themeMode: ThemeMode.light,
      overrides: defaultOverrides(
        authRepository: FakeAuthRepository(),
      ),
    );

    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.backgroundColor, AppTheme.lightTheme.colorScheme.surface);

    final dialogContent = tester.getSize(
      find
          .descendant(
            of: find.byType(Dialog),
            matching: find.byType(ConstrainedBox),
          )
          .first,
    );
    expect(
        dialogContent.width, lessThanOrEqualTo(AppBreakpoints.dialogMaxWidth));
    expect(tester.takeException(), isNull);
  });
}
