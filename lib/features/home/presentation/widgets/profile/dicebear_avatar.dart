import 'package:dicebear_core/dicebear_core.dart';
import 'package:dicebear_styles/avataaars.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../auth/domain/entities/user_avatar.dart';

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

class DiceBearAvatar extends StatelessWidget {
  final String seed;
  final String backgroundColor;
  final double size;

  const DiceBearAvatar({
    required this.seed,
    required this.backgroundColor,
    this.size = 72,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = UserAvatar(
      style: UserAvatarStyle.avataaars,
      seed: seed,
      backgroundColor: backgroundColor,
    );

    return ClipOval(
      child: SvgPicture.string(
        buildAvatarSvg(avatar),
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}
