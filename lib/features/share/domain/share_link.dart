import 'package:flutter/foundation.dart';

/// Builds the public hash URL for a shared itinerary.
class ShareLink {
  ShareLink._();

  static const fallbackOrigin = 'https://travvl.vercel.app';

  static String forShareId(String shareId, {Uri? base}) {
    final uri = base ?? (kIsWeb ? Uri.base : Uri.parse(fallbackOrigin));
    final origin = uri.hasScheme && uri.host.isNotEmpty
        ? uri.origin
        : fallbackOrigin;
    return '$origin/#/share/$shareId';
  }

  /// Path used by go_router (`/share/:shareId`).
  static String pathFor(String shareId) => '/share/$shareId';

  /// Reads a `/share/:id` deep link from a hash or path URL.
  static String? deepLinkPath({Uri? base, String? matchedLocation}) {
    if (matchedLocation != null && matchedLocation.startsWith('/share/')) {
      return matchedLocation;
    }

    final uri = base ?? Uri.base;
    final fragment = uri.fragment;
    if (fragment.startsWith('/share/')) {
      return fragment.split('?').first;
    }
    if (fragment.startsWith('share/')) {
      return '/${fragment.split('?').first}';
    }
    if (uri.path.startsWith('/share/')) {
      return uri.path;
    }
    return null;
  }
}
