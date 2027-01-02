import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/share_provider.dart';
import '../widgets/shared_itinerary_view.dart';

class PublicSharePage extends ConsumerWidget {
  final String shareId;

  const PublicSharePage({super.key, required this.shareId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(effectiveLanguageCodeProvider);
    final itineraryAsync = ref.watch(publicItineraryProvider(shareId));
    final auth = ref.watch(authStateProvider);
    final signedIn = auth.valueOrNull != null;

    return Scaffold(
      backgroundColor: AppColors.background(context),
      appBar: AppBar(
        title: Text(context.tr('shared_itinerary')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (signedIn) {
              context.go(RouteConstants.home);
            } else if (context.canPop()) {
              context.pop();
            }
          },
        ),
      ),
      body: ResponsiveBody(
        child: itineraryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const _ShareNotFound(),
          data: (itinerary) {
            if (itinerary == null) return const _ShareNotFound();
            return SharedItineraryView(
              itinerary: itinerary,
              footer: signedIn
                  ? _SaveItineraryBar(shareId: shareId)
                  : null,
            );
          },
        ),
      ),
    );
  }
}

class _ShareNotFound extends StatelessWidget {
  const _ShareNotFound();

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('share-not-found'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.link_off,
              size: 64,
              color: AppColors.textTertiary(context),
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('share_not_found'),
              style: AppTextStyles.h4,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveItineraryBar extends ConsumerWidget {
  final String shareId;

  const _SaveItineraryBar({required this.shareId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ownAsync = ref.watch(isOwnShareProvider(shareId));
    final savedAsync = ref.watch(isSavedItineraryProvider(shareId));
    final itinerary = ref.watch(publicItineraryProvider(shareId)).valueOrNull;
    final busy = ref.watch(shareControllerProvider).isLoading;

    if (ownAsync.isLoading || savedAsync.isLoading) {
      return const SizedBox.shrink();
    }
    if (ownAsync.valueOrNull == true) {
      return const SizedBox.shrink();
    }

    final saved = savedAsync.valueOrNull ?? false;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: saved
          ? OutlinedButton.icon(
              key: const Key('share-unsave-button'),
              onPressed: busy
                  ? null
                  : () async {
                      await ref
                          .read(shareControllerProvider.notifier)
                          .removeSaved(shareId);
                      ref.invalidate(isSavedItineraryProvider(shareId));
                    },
              icon: const Icon(Icons.bookmark_remove_outlined),
              label: Text(context.tr('share_remove_saved')),
            )
          : ElevatedButton.icon(
              key: const Key('share-save-button'),
              onPressed: busy || itinerary == null
                  ? null
                  : () async {
                      final ok = await ref
                          .read(shareControllerProvider.notifier)
                          .save(shareId: shareId, itinerary: itinerary);
                      if (!context.mounted) return;
                      if (ok) {
                        ref.invalidate(isSavedItineraryProvider(shareId));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.tr('share_saved'))),
                        );
                      }
                    },
              icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(context.tr('save')),
            ),
    );
  }
}
