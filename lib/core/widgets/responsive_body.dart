import 'package:flutter/material.dart';

/// Shared desktop/mobile layout constraints used across Travl screens.
class AppBreakpoints {
  AppBreakpoints._();

  static const double authMaxWidth = 440;
  static const double contentMaxWidth = 720;
  static const double formMaxWidth = 560;
  static const double dialogMaxWidth = 420;
}

/// Centers [child] and caps its width on large screens without changing
/// the mobile layout. The child keeps the full available height.
class ResponsiveBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final Alignment alignment;

  const ResponsiveBody({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
    this.alignment = Alignment.topCenter,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth.clamp(0, maxWidth).toDouble()
            : maxWidth;
        final height =
            constraints.maxHeight.isFinite ? constraints.maxHeight : null;

        return Align(
          alignment: alignment,
          child: SizedBox(
            width: width,
            height: height,
            child: child,
          ),
        );
      },
    );
  }
}
