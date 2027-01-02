import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/utils/firestore_errors.dart';
import 'package:travl/features/auth/domain/auth_session_stream.dart';

void main() {
  test('permission-denied detects FirebaseException and string errors', () {
    expect(
      isPermissionDenied(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Missing or insufficient permissions.',
        ),
      ),
      isTrue,
    );
    expect(
      isPermissionDenied(
        '[cloud_firestore/permission-denied] Missing or insufficient permissions.',
      ),
      isTrue,
    );
    expect(isPermissionDenied(Exception('network')), isFalse);
  });

  test('signed-out permission-denied becomes a null session', () async {
    final controller = StreamController<String?>();
    final values = <String?>[];
    final errors = <Object>[];

    final sub = emitNullOnSignedOutPermissionDenied<String>(
      source: controller.stream,
      isSignedIn: () => false,
    ).listen(values.add, onError: errors.add);

    controller.add('ada');
    controller.addError(
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Missing or insufficient permissions.',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    await controller.close();

    expect(values, ['ada', null]);
    expect(errors, isEmpty);
  });

  test('permission-denied while still signed in stays an error', () async {
    final controller = StreamController<String?>();
    final errors = <Object>[];

    final sub = emitNullOnSignedOutPermissionDenied<String>(
      source: controller.stream,
      isSignedIn: () => true,
    ).listen((_) {}, onError: errors.add);

    controller.addError(
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Missing or insufficient permissions.',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    await controller.close();

    expect(errors, isNotEmpty);
  });
}
