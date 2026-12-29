import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/passport/presentation/passport_pager_scroll_behavior.dart';

void main() {
  test('mouse drag is enabled on desktop and web, not on mobile', () {
    expect(
      passportPagerAllowsMouseDrag(
        isWeb: false,
        platform: TargetPlatform.android,
      ),
      isFalse,
    );
    expect(
      passportPagerAllowsMouseDrag(
        isWeb: false,
        platform: TargetPlatform.iOS,
      ),
      isFalse,
    );
    expect(
      passportPagerAllowsMouseDrag(
        isWeb: false,
        platform: TargetPlatform.linux,
      ),
      isTrue,
    );
    expect(
      passportPagerAllowsMouseDrag(
        isWeb: false,
        platform: TargetPlatform.macOS,
      ),
      isTrue,
    );
    expect(
      passportPagerAllowsMouseDrag(
        isWeb: true,
        platform: TargetPlatform.android,
      ),
      isTrue,
    );
  });
}
