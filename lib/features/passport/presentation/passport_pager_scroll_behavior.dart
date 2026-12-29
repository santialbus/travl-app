import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Whether the passport pager should treat mouse pointers as drag devices.
///
/// Mobile stays touch-only. Desktop and web add mouse dragging so the cover
/// can be opened without a touch swipe.
bool passportPagerAllowsMouseDrag({
  bool? isWeb,
  TargetPlatform? platform,
}) {
  if (isWeb ?? kIsWeb) return true;
  switch (platform ?? defaultTargetPlatform) {
    case TargetPlatform.linux:
    case TargetPlatform.macOS:
    case TargetPlatform.windows:
      return true;
    case TargetPlatform.android:
    case TargetPlatform.iOS:
    case TargetPlatform.fuchsia:
      return false;
  }
}

/// Scroll behavior scoped to the passport [PageView].
class PassportPagerScrollBehavior extends MaterialScrollBehavior {
  const PassportPagerScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices {
    final devices = Set<PointerDeviceKind>.of(super.dragDevices);
    if (passportPagerAllowsMouseDrag()) {
      devices.add(PointerDeviceKind.mouse);
    }
    return devices;
  }
}
