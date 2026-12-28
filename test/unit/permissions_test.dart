import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/auth/presentation/providers/auth_provider.dart';
import 'package:travl/features/trip/domain/entities/trip_entity.dart';
import 'package:travl/features/trip/presentation/providers/permissions_provider.dart';
import 'package:travl/features/trip/presentation/providers/trip_provider.dart';

import '../helpers/fixtures.dart';

void main() {
  group('MemberEntity roles', () {
    test('host can invite, edit, delete, manage roles and delete the trip', () {
      final host = member(userId: 'h', role: 'host');

      expect(host.isHost, isTrue);
      expect(host.canInviteMembers, isTrue);
      expect(host.canEditActivities, isTrue);
      expect(host.canDeleteActivities, isTrue);
      expect(host.canManageRoles, isTrue);
      expect(host.canDeleteTrip, isTrue);
      expect(host.canAddExpenses, isTrue);
    });

    test('cohost can invite, edit and delete but cannot manage roles', () {
      final cohost = member(userId: 'c', role: 'cohost');

      expect(cohost.isCoHost, isTrue);
      expect(cohost.canInviteMembers, isTrue);
      expect(cohost.canEditActivities, isTrue);
      expect(cohost.canDeleteActivities, isTrue);
      expect(cohost.canManageRoles, isFalse);
      expect(cohost.canDeleteTrip, isFalse);
      expect(cohost.canEditTripDetails, isTrue);
    });

    test('member can add content but cannot invite, edit or delete', () {
      final regular = member(userId: 'm', role: 'member');

      expect(regular.isMember, isTrue);
      expect(regular.canAddActivities, isTrue);
      expect(regular.canAddExpenses, isTrue);
      expect(regular.canInviteMembers, isFalse);
      expect(regular.canEditActivities, isFalse);
      expect(regular.canDeleteActivities, isFalse);
      expect(regular.canManageRoles, isFalse);
      expect(regular.canDeleteTrip, isFalse);
    });
  });

  group('TripEntity membership', () {
    test('detects owner and members', () {
      final trip = testTrip();

      expect(trip.isOwner('user-1'), isTrue);
      expect(trip.isOwner('user-3'), isFalse);
      expect(trip.isMember('user-3'), isTrue);
      expect(trip.isMember('stranger'), isFalse);
      expect(trip.isCoHost('user-2'), isTrue);
      expect(trip.canEditTripDetails('user-1'), isTrue);
      expect(trip.canEditTripDetails('user-2'), isTrue);
      expect(trip.canEditTripDetails('user-3'), isFalse);
    });

    test('identifies the host who cannot leave the trip', () {
      final trip = testTrip();

      expect(trip.isOwner(trip.ownerId), isTrue);
      expect(trip.isOwner('user-3'), isFalse);
    });
  });

  group('MemberPermissions maps', () {
    test('default member and view-only factories', () {
      final defaults = MemberPermissions.defaultMember();
      final viewOnly = MemberPermissions.viewOnly();

      expect(defaults.canAddActivities, isTrue);
      expect(defaults.canDeleteActivities, isFalse);
      expect(viewOnly.canAddActivities, isFalse);
      expect(viewOnly.canAddExpenses, isFalse);
    });

    test('fromMap fills missing keys and copyWith overrides them', () {
      final parsed = MemberPermissions.fromMap({});
      expect(parsed.canAddActivities, isTrue);
      expect(parsed.canDeleteActivities, isFalse);

      final updated = parsed.copyWith(canDeleteActivities: true);
      expect(updated.canDeleteActivities, isTrue);
      expect(updated.toMap()['canDeleteActivities'], isTrue);
    });
  });

  group('permissions providers', () {
    Future<ProviderContainer> containerFor(String userId) async {
      final trip = testTrip();
      final container = ProviderContainer(
        overrides: [
          tripStreamProvider.overrideWith((ref, tripId) => Stream.value(trip)),
          authStateProvider.overrideWith(
            (ref) => Stream.value(testUser(id: userId)),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(tripStreamProvider('trip-1').future);
      await container.read(authStateProvider.future);
      return container;
    }

    test('exposes host permissions', () async {
      final container = await containerFor('user-1');

      expect(container.read(currentMemberProvider('trip-1'))?.isHost, isTrue);
      expect(container.read(canInviteMembersProvider('trip-1')), isTrue);
      expect(container.read(canEditActivitiesProvider('trip-1')), isTrue);
      expect(container.read(canDeleteActivitiesProvider('trip-1')), isTrue);
      expect(container.read(canManageRolesProvider('trip-1')), isTrue);
    });

    test('exposes cohost permissions', () async {
      final container = await containerFor('user-2');

      expect(container.read(currentMemberProvider('trip-1'))?.isCoHost, isTrue);
      expect(container.read(canInviteMembersProvider('trip-1')), isTrue);
      expect(container.read(canManageRolesProvider('trip-1')), isFalse);
    });

    test('exposes member permissions', () async {
      final container = await containerFor('user-3');

      expect(container.read(currentMemberProvider('trip-1'))?.isMember, isTrue);
      expect(container.read(canInviteMembersProvider('trip-1')), isFalse);
      expect(container.read(canEditActivitiesProvider('trip-1')), isFalse);
      expect(container.read(canDeleteActivitiesProvider('trip-1')), isFalse);
    });

    test('returns no member when the user is signed out', () async {
      final trip = testTrip();
      final container = ProviderContainer(
        overrides: [
          tripStreamProvider.overrideWith((ref, tripId) => Stream.value(trip)),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authStateProvider.future);
      expect(container.read(currentMemberProvider('trip-1')), isNull);
      expect(container.read(canInviteMembersProvider('trip-1')), isFalse);
    });
  });

  group('archived read-only mode', () {
    bool canInviteInUi({required bool isReadOnly, required MemberEntity member}) {
      return !isReadOnly && member.canInviteMembers;
    }

    test('read-only archived trips hide invite even for the host', () {
      final host = member(userId: 'h', role: 'host');

      expect(host.canInviteMembers, isTrue);
      expect(canInviteInUi(isReadOnly: true, member: host), isFalse);
      expect(canInviteInUi(isReadOnly: false, member: host), isTrue);
    });
  });
}
