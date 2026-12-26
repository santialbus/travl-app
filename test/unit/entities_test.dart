import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/constants/route_constants.dart';
import 'package:travl/core/errors/failures.dart';
import 'package:travl/features/trip/domain/entities/activity_entity.dart';
import 'package:travl/features/trip/domain/entities/checklist_item_entity.dart';
import 'package:travl/features/trip/domain/entities/expense_entity.dart';

void main() {
  test('activity and checklist enums fall back safely', () {
    expect(ActivityType.fromString('flight'), ActivityType.flight);
    expect(ActivityType.fromString('nope'), ActivityType.note);
    expect(ChecklistType.fromString('during'), ChecklistType.during);
    expect(ChecklistType.fromString('nope'), ChecklistType.preTip);
    expect(ExpenseCategory.fromString('food'), ExpenseCategory.food);
  });

  test('route constants expose the current paths', () {
    expect(RouteConstants.splash, '/');
    expect(RouteConstants.auth, '/auth');
    expect(RouteConstants.home, '/home');
    expect(RouteConstants.createTrip, '/create-trip');
    expect(RouteConstants.tripDashboard, '/trip/:tripId');
    expect(RouteConstants.qrScanner, '/qr-scanner');
    expect(RouteConstants.notifications, '/notifications');
  });

  test('failure types keep their messages', () {
    expect(const ServerFailure('down').message, 'down');
    expect(const AuthFailure('denied').message, 'denied');
    expect(const ValidationFailure('bad').message, 'bad');
    expect(const NetworkFailure('offline').message, 'offline');
    expect(const CacheFailure('miss').message, 'miss');
  });
}
