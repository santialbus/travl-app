import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:travl/features/auth/domain/entities/user_avatar.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/utils/firestore_errors.dart';

UserAvatar? avatarFromProfileData(Map<String, dynamic>? data) {
  if (data == null) return null;

  final avatarData = data[FirebaseConstants.userAvatarField];
  if (avatarData == null) return null;

  final avatar = Map<String, dynamic>.from(avatarData as Map);
  final seed = avatar['seed'] as String?;
  if (seed == null || seed.isEmpty) return null;

  return UserAvatar(
    style: UserAvatarStyle.values.firstWhere(
      (style) => style.name == avatar['style'],
      orElse: () => UserAvatarStyle.avataaars,
    ),
    seed: seed,
    backgroundColor: avatar['backgroundColor'] as String? ?? 'b6e3f4',
  );
}

final userAvatarProvider =
    StreamProvider.family<UserAvatar?, String>((ref, userId) {
  return FirebaseFirestore.instance
      .collection('publicProfiles')
      .doc(userId)
      .snapshots()
      .map((doc) {
    if (!doc.exists) return null;
    return avatarFromProfileData(doc.data());
  }).handleError((Object error) {
    if (isPermissionDenied(error)) return;
    throw error;
  });
});
