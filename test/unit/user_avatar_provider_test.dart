import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/auth/domain/entities/user_avatar.dart';
import 'package:travl/features/trip/presentation/providers/user_avatar_provider.dart';

void main() {
  test('parses avatar seed and background from a public profile', () {
    final avatar = avatarFromProfileData({
      'name': 'Quinn',
      'avatar': {
        'style': 'avataaars',
        'seed': 'saved-seed',
        'backgroundColor': 'ffd5dc',
      },
    });

    expect(avatar, isNotNull);
    expect(avatar!.seed, 'saved-seed');
    expect(avatar.backgroundColor, 'ffd5dc');
    expect(avatar.style, UserAvatarStyle.avataaars);
  });

  test('returns null when the avatar was cleared', () {
    expect(avatarFromProfileData({'name': 'Quinn'}), isNull);
    expect(avatarFromProfileData({'name': 'Quinn', 'avatar': null}), isNull);
  });
}
