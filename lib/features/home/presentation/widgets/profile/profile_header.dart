import 'package:dicebear_core/dicebear_core.dart';
import 'package:dicebear_styles/avataaars.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../auth/domain/entities/user_avatar.dart';

class ProfileHeader extends StatelessWidget {
  final String name;
  final String email;
  final String? nickname;
  final String? photoUrl;
  final UserAvatar? avatar;
  final VoidCallback onAvatarTap;

  const ProfileHeader({
    required this.name,
    required this.email,
    this.nickname,
    this.photoUrl,
    this.avatar,
    required this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Column(
        children: [
          GestureDetector(
            onTap: onAvatarTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 108,
                  height: 108,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.primaryGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.18),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface(context),
                    ),
                    padding: const EdgeInsets.all(2),
                    child: ClipOval(
                      child: AvatarContent(
                        name: name,
                        photoUrl: photoUrl,
                        avatar: avatar,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -2,
                  bottom: 2,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.background(context),
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            name.isNotEmpty ? name : 'User',
            style: AppTextStyles.h3,
            textAlign: TextAlign.center,
          ),
          if (nickname != null && nickname!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '@$nickname',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 5),
          Text(
            email,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onAvatarTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.face_retouching_natural,
                  size: 15,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  avatar == null ? 'Create avatar' : 'Change avatar',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AvatarContent extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final UserAvatar? avatar;

  String buildAvatarSvg(UserAvatar avatar) {
    final style = Style.parse(avataaars);
    final dicebearAvatar = Avatar(
      style,
      {
        'seed': avatar.seed,
        'backgroundColor': [avatar.backgroundColor],
      },
    );

    return dicebearAvatar.svg;
  }

  const AvatarContent({
    required this.name,
    this.photoUrl,
    this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    if (avatar != null) {
      return ClipOval(
        child: SvgPicture.string(
          buildAvatarSvg(avatar!),
          fit: BoxFit.cover,
        ),
      );
    }

    if (photoUrl != null) {
      return ClipOval(
        child: Image.network(
          photoUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _initial,
        ),
      );
    }

    return _initial;
  }

  Widget get _initial => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: AppTextStyles.h1.copyWith(color: Colors.white),
        ),
      );
}
