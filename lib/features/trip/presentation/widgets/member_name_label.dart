import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/users_provider.dart';

/// Display name plus optional @nick, used in members and expense participants.
class MemberNameLabel extends ConsumerWidget {
  final String userId;
  final String? displayName;
  final TextStyle? nameStyle;
  final bool compact;

  const MemberNameLabel({
    super.key,
    required this.userId,
    this.displayName,
    this.nameStyle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nameAsync = ref.watch(userNameProvider(userId));
    final nickAsync = ref.watch(userNicknameProvider(userId));
    final name = nameAsync.maybeWhen(data: (n) => n, orElse: () => '...');
    final nick = nickAsync.maybeWhen(data: (n) => n, orElse: () => null);
    final resolvedName = displayName ?? name;

    if (compact) {
      final label = (nick == null || nick.isEmpty)
          ? resolvedName
          : '$resolvedName (@$nick)';
      return Text(
        label,
        style: nameStyle ?? AppTextStyles.bodyMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          resolvedName,
          style: nameStyle ?? AppTextStyles.bodyMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (nick != null && nick.isNotEmpty)
          Text(
            '@$nick',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textTertiary(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}
