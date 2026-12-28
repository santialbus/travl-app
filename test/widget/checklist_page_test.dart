import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/trip/domain/entities/checklist_item_entity.dart';
import 'package:travl/features/trip/presentation/pages/checklist_page.dart';
import 'package:travl/features/trip/presentation/providers/checklist_provider.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  ChecklistItemEntity passport({bool isDone = false}) {
    return ChecklistItemEntity(
      id: 'item-1',
      tripId: 'trip-1',
      title: 'Pasaporte',
      isDone: isDone,
      type: ChecklistType.preTip,
      createdAt: DateTime.utc(2026, 6, 1),
    );
  }

  testWidgets('confirming delete removes the checklist item', (tester) async {
    final checklist = FakeChecklistRepository(items: [passport()]);
    addTearDown(checklist.dispose);

    await pumpApp(
      tester,
      const Scaffold(body: ChecklistPage(tripId: 'trip-1')),
      overrides: [
        ...defaultOverrides(),
        checklistRepositoryProvider.overrideWithValue(checklist),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Pasaporte'), findsOneWidget);

    await tester.tap(find.byKey(const Key('checklist-delete-item-1')));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.get('delete', 'en')));
    await tester.pumpAndSettle();

    expect(checklist.deleteCalls, 1);
    expect(checklist.lastDeletedId, 'item-1');
    expect(find.text('Pasaporte'), findsNothing);
  });

  testWidgets('swipe delete also persists checklist removal', (tester) async {
    final checklist = FakeChecklistRepository(items: [passport(isDone: true)]);
    addTearDown(checklist.dispose);

    await pumpApp(
      tester,
      const Scaffold(body: ChecklistPage(tripId: 'trip-1')),
      overrides: [
        ...defaultOverrides(),
        checklistRepositoryProvider.overrideWithValue(checklist),
      ],
    );
    await tester.pumpAndSettle();

    await tester.fling(find.text('Pasaporte'), const Offset(-500, 0), 1000);
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.get('delete', 'en')));
    await tester.pumpAndSettle();

    expect(checklist.deleteCalls, 1);
    expect(find.text('Pasaporte'), findsNothing);
  });
}
