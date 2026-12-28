import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:travl/features/home/presentation/widgets/profile/dicebear_avatar.dart';
import 'package:travl/features/trip/presentation/providers/user_avatar_provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class MemberAvatar extends ConsumerWidget {
  final String userId;
  final String name;
  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final TextStyle? textStyle;

  const MemberAvatar({
    super.key,
    required this.userId,
    required this.name,
    this.size = 36,
    this.backgroundColor,
    this.foregroundColor,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatarAsync = ref.watch(userAvatarProvider(userId));
    final avatar = avatarAsync.maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.card(context),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: avatar == null
          ? Center(
              child: Text(
                initial,
                style: (textStyle ?? AppTextStyles.labelLarge).copyWith(
                  color: foregroundColor,
                ),
              ),
            )
          : DiceBearAvatar(
              seed: avatar.seed,
              backgroundColor: avatar.backgroundColor,
              size: size,
            ),
    );
  }
}
