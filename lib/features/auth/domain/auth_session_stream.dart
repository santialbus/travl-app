import 'dart:async';

import '../../../core/utils/firestore_errors.dart';

/// Maps a signed-in profile stream so a permission-denied that arrives after
/// sign-out becomes a signed-out session instead of a stream error.
Stream<T?> emitNullOnSignedOutPermissionDenied<T>({
  required Stream<T?> source,
  required bool Function() isSignedIn,
}) {
  return source.transform(
    StreamTransformer<T?, T?>.fromHandlers(
      handleData: (value, sink) => sink.add(value),
      handleError: (error, stackTrace, sink) {
        if (!isSignedIn() && isPermissionDenied(error)) {
          sink.add(null);
          return;
        }
        sink.addError(error, stackTrace);
      },
    ),
  );
}
