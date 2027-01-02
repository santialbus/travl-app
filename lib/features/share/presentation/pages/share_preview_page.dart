import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../trip/presentation/providers/trip_provider.dart';
import '../../domain/share_link.dart';
import '../providers/share_provider.dart';
import '../widgets/shared_itinerary_view.dart';

class SharePreviewPage extends ConsumerWidget {
  final String tripId;

  const SharePreviewPage({super.key, required this.tripId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(effectiveLanguageCodeProvider);
    final tripAsync = ref.watch(tripStreamProvider(tripId));
    final authAsync = ref.watch(authStateProvider);

    return tripAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) =>
          _PreviewError(message: context.tr('failed_to_load_trip')),
      data: (trip) {
        return authAsync.when(
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) =>
              _PreviewError(message: context.tr('failed_to_load_trip')),
          data: (user) {
            if (user == null || trip.ownerId != user.id) {
              return _PreviewError(message: context.tr('share_owner_only'));
            }
            return _SharePreviewBody(tripId: tripId, shareId: trip.shareId);
          },
        );
      },
    );
  }
}

class _SharePreviewBody extends ConsumerWidget {
  final String tripId;
  final String? shareId;

  const _SharePreviewBody({required this.tripId, required this.shareId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final previewAsync = ref.watch(sanitizedPreviewProvider(tripId));
    final busy = ref.watch(shareControllerProvider).isLoading;
    final published = shareId != null && shareId!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background(context),
      appBar: AppBar(
        title: Text(context.tr('share_itinerary')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/trip/$tripId'),
        ),
      ),
      body: ResponsiveBody(
        child: previewAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text('${context.tr('error_generic')}: $e'),
          ),
          data: (itinerary) {
            return Column(
              children: [
                const _ReviewWarning(),
                Expanded(
                  child: SharedItineraryView(itinerary: itinerary),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: published
                        ? _PublishedActions(
                            tripId: tripId,
                            shareId: shareId!,
                            busy: busy,
                          )
                        : SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              key: const Key('share-publish-button'),
                              onPressed:
                                  busy ? null : () => _publish(context, ref),
                              icon: const Icon(Icons.public),
                              label: Text(context.tr('share_publish')),
                            ),
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _publish(BuildContext context, WidgetRef ref) async {
    final id = await ref.read(shareControllerProvider.notifier).publish(tripId);
    if (!context.mounted) return;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('share_publish_failed'))),
      );
      return;
    }
    ref.invalidate(tripStreamProvider(tripId));
    await _copyLink(context, id);
  }
}

class _ReviewWarning extends StatelessWidget {
  const _ReviewWarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('share-preview-warning'),
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.tr('share_review_warning'),
              style: AppTextStyles.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _PublishedActions extends ConsumerWidget {
  final String tripId;
  final String shareId;
  final bool busy;

  const _PublishedActions({
    required this.tripId,
    required this.shareId,
    required this.busy,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = ShareLink.forShareId(shareId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.card(context),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            link,
            key: const Key('share-link-text'),
            style: AppTextStyles.bodySmall,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('share-copy-button'),
                onPressed: busy ? null : () => _copyLink(context, shareId),
                icon: const Icon(Icons.copy, size: 18),
                label: Text(context.tr('share_copy_link')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                key: const Key('share-native-button'),
                onPressed: busy
                    ? null
                    : () => Share.share(
                          context.tr(
                            'share_link_message',
                            params: {'link': link},
                          ),
                        ),
                icon: const Icon(Icons.ios_share, size: 18),
                label: Text(context.tr('share_send_link')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('share-update-button'),
                onPressed: busy ? null : () => _update(context, ref),
                child: Text(context.tr('share_update')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextButton(
                key: const Key('share-disable-button'),
                onPressed: busy ? null : () => _disable(context, ref),
                child: Text(
                  context.tr('share_disable'),
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _update(BuildContext context, WidgetRef ref) async {
    final ok = await ref.read(shareControllerProvider.notifier).update(tripId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? context.tr('share_updated') : context.tr('share_update_failed'),
        ),
      ),
    );
    if (ok) {
      ref.invalidate(sanitizedPreviewProvider(tripId));
    }
  }

  Future<void> _disable(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('share_disable_q')),
        content: Text(context.tr('share_disable_desc')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              context.tr('share_disable'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final ok = await ref.read(shareControllerProvider.notifier).disable(tripId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? context.tr('share_disabled') : context.tr('share_disable_failed'),
        ),
      ),
    );
    if (ok) {
      ref.invalidate(tripStreamProvider(tripId));
    }
  }
}

Future<void> _copyLink(BuildContext context, String shareId) async {
  final link = ShareLink.forShareId(shareId);
  await Clipboard.setData(ClipboardData(text: link));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(context.tr('share_link_copied'))),
  );
}

class _PreviewError extends StatelessWidget {
  final String message;

  const _PreviewError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, style: AppTextStyles.h4, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
