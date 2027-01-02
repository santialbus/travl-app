import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/home/presentation/widgets/trips_tab.dart';
import 'package:travl/features/share/domain/shared_itinerary.dart';
import 'package:travl/features/share/presentation/pages/public_share_page.dart';
import 'package:travl/features/share/presentation/pages/share_preview_page.dart';
import 'package:travl/features/trip/presentation/providers/trip_provider.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump_app.dart';

SharedItinerary _sampleItinerary() {
  return SharedItinerary(
    name: 'Lisbon weekend',
    destination: 'Lisbon',
    startDate: DateTime.utc(2026, 6, 1),
    endDate: DateTime.utc(2026, 6, 3),
    days: [
      SharedDay(
        date: DateTime.utc(2026, 6, 1),
        title: 'Day 1',
        dayNumber: 1,
        activities: const [
          SharedActivity(
            type: 'flight',
            title: 'Flight to Lisbon',
            time: null,
          ),
          SharedActivity(
            type: 'food',
            title: 'Lunch at Time Out',
            description: 'Meet at the market',
            locationName: 'Time Out Market',
          ),
        ],
      ),
    ],
  );
}

void main() {
  testWidgets('preview shows the review warning', (tester) async {
    final shares = FakeShareRepository(preview: _sampleItinerary());

    await pumpApp(
      tester,
      const SharePreviewPage(tripId: 'trip-1'),
      overrides: [
        ...defaultOverrides(
          shareRepository: shares,
          languageCode: 'es',
        ),
        tripStreamProvider.overrideWith(
          (ref, tripId) => Stream.value(testTrip()),
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('share-preview-warning')), findsOneWidget);
    expect(
      find.text(AppStrings.get('share_review_warning', 'es')),
      findsOneWidget,
    );
    expect(find.text('Flight to Lisbon'), findsOneWidget);
    expect(find.text('IB3456SECRET'), findsNothing);
    expect(find.text('SECRET-BOOKING-XYZ'), findsNothing);
  });

  testWidgets('public page hides booking, flight numbers and invite codes',
      (tester) async {
    final shares = FakeShareRepository(publicItinerary: _sampleItinerary());

    await pumpApp(
      tester,
      const PublicSharePage(shareId: 'abcdefghijklmnopqrstuv'),
      overrides: defaultOverrides(
        shareRepository: shares,
        authRepository: FakeAuthRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lisbon weekend'), findsOneWidget);
    expect(find.text('Flight to Lisbon'), findsOneWidget);
    expect(find.text('Lunch at Time Out'), findsOneWidget);
    expect(find.text('Meet at the market'), findsOneWidget);
    expect(find.textContaining('IB3456'), findsNothing);
    expect(find.textContaining('SECRET-BOOKING'), findsNothing);
    expect(find.textContaining('TRVL-'), findsNothing);
    expect(find.byKey(const Key('share-save-button')), findsNothing);
  });

  testWidgets('unknown or disabled links show the same not-found message',
      (tester) async {
    await pumpApp(
      tester,
      const PublicSharePage(shareId: 'abcdefghijklmnopqrstuv'),
      overrides: defaultOverrides(
        shareRepository: FakeShareRepository(),
        authRepository: FakeAuthRepository(),
        languageCode: 'es',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('share-not-found')), findsOneWidget);
    expect(
      find.text(AppStrings.get('share_not_found', 'es')),
      findsOneWidget,
    );
    expect(find.text('auth'), findsNothing);
  });

  testWidgets('signed-in users can save someone else\'s itinerary',
      (tester) async {
    final shares = FakeShareRepository(publicItinerary: _sampleItinerary());

    await pumpApp(
      tester,
      const PublicSharePage(shareId: 'abcdefghijklmnopqrstuv'),
      overrides: defaultOverrides(shareRepository: shares),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('share-save-button')), findsOneWidget);
  });

  testWidgets('shared section appears above archived trips', (tester) async {
    final archived = testTrip(
      id: 'trip-archived',
      name: 'Old trip',
      destination: 'Rome',
      startDate: DateTime.now().subtract(const Duration(days: 40)),
      endDate: DateTime.now().subtract(const Duration(days: 36)),
    );
    final upcoming = testTrip(
      id: 'trip-upcoming',
      startDate: DateTime.now().add(const Duration(days: 3)),
      endDate: DateTime.now().add(const Duration(days: 6)),
    );
    final shares = FakeShareRepository(
      saved: [
        SavedItinerary(
          shareId: 'abcdefghijklmnopqrstuv',
          savedAt: DateTime.utc(2026, 12, 1),
          name: 'Friend trip',
          destination: 'Porto',
          startDate: DateTime.utc(2026, 7, 1),
          endDate: DateTime.utc(2026, 7, 4),
        ),
      ],
    );

    await pumpApp(
      tester,
      const TripsTab(userId: 'user-1'),
      overrides: defaultOverrides(
        languageCode: 'es',
        tripRepository: FakeTripRepository(trips: [upcoming, archived]),
        shareRepository: shares,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('section-shared')), findsOneWidget);
    expect(find.byKey(const Key('section-archived')), findsOneWidget);
    expect(find.text(AppStrings.get('shared_section', 'es')), findsWidgets);

    final sharedY =
        tester.getTopLeft(find.byKey(const Key('section-shared'))).dy;
    final archivedY =
        tester.getTopLeft(find.byKey(const Key('section-archived'))).dy;
    expect(sharedY, lessThan(archivedY));
  });
}
