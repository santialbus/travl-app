import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user_avatar.dart';
import '../../domain/entities/user_entity.dart';
import '../../../../core/constants/firebase_constants.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.name,
    super.nickname,
    required super.email,
    super.photoUrl,
    super.avatar,
    required super.tripsOwned,
    required super.tripsJoined,
    required super.createdAt,
    required super.preferredCurrency,
  });

  factory UserModel.fromFirebaseUser({
    required String uid,
    required String name,
    required String email,
    String? nickname,
    String? photoUrl,
  }) {
    return UserModel(
      id: uid,
      name: name,
      nickname: nickname,
      email: email,
      photoUrl: photoUrl,
      avatar: null,
      tripsOwned: [],
      tripsJoined: [],
      createdAt: DateTime.now(),
      preferredCurrency: 'EUR',
    );
  }

  /// A nickname claim can briefly merge `{nickname}` onto `users/{uid}`
  /// before the full profile exists. Those stubs are not signed-in users.
  static bool isCompleteAuthProfile(Map<String, dynamic>? data) {
    if (data == null) return false;
    final email = data[FirebaseConstants.userEmailField];
    return email is String && email.isNotEmpty;
  }

  static Map<String, dynamic>? dataFromSnapshot(DocumentSnapshot doc) {
    if (!doc.exists) return null;
    final raw = doc.data();
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  /// Returns null when the snapshot is missing or still a nickname stub.
  static UserModel? tryFromAuthSnapshot(DocumentSnapshot doc) {
    final data = dataFromSnapshot(doc);
    if (!isCompleteAuthProfile(data)) return null;
    return UserModel.fromMap(data!, id: doc.id);
  }

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = dataFromSnapshot(doc) ?? <String, dynamic>{};
    return UserModel.fromMap(data, id: doc.id);
  }

  factory UserModel.fromMap(Map<String, dynamic> data, {String? id}) {
    final userId = id ?? data[FirebaseConstants.userIdField] as String? ?? '';
    final avatarData = data[FirebaseConstants.userAvatarField] as Map?;

    return UserModel(
      id: userId,
      name: data[FirebaseConstants.userNameField] ?? '',
      nickname: data[FirebaseConstants.userNicknameField] as String?,
      email: data[FirebaseConstants.userEmailField] ?? '',
      photoUrl: data[FirebaseConstants.userPhotoUrlField],
      avatar: avatarData == null
          ? null
          : UserAvatar(
              style: UserAvatarStyle.values.firstWhere(
                (style) => style.name == avatarData['style'],
                orElse: () => UserAvatarStyle.avataaars,
              ),
              seed: avatarData['seed'] as String? ?? userId,
              backgroundColor:
                  avatarData['backgroundColor'] as String? ?? 'b6e3f4',
            ),
      tripsOwned:
          List<String>.from(data[FirebaseConstants.userTripsOwnedField] ?? []),
      tripsJoined:
          List<String>.from(data[FirebaseConstants.userTripsJoinedField] ?? []),
      createdAt:
          _asDateTime(data[FirebaseConstants.userCreatedAtField]) ?? DateTime.now(),
      preferredCurrency:
          data[FirebaseConstants.userPreferredCurrencyField] ?? 'EUR',
    );
  }

  Map<String, dynamic> toFirestore() => toMap();

  Map<String, dynamic> toMap() {
    return {
      FirebaseConstants.userIdField: id,
      FirebaseConstants.userNameField: name,
      if (nickname != null && nickname!.isNotEmpty)
        FirebaseConstants.userNicknameField: nickname,
      FirebaseConstants.userEmailField: email,
      FirebaseConstants.userPhotoUrlField: photoUrl,
      FirebaseConstants.userAvatarField: avatar == null
          ? null
          : {
              'style': avatar!.style.name,
              'seed': avatar!.seed,
              'backgroundColor': avatar!.backgroundColor,
            },
      FirebaseConstants.userTripsOwnedField: tripsOwned,
      FirebaseConstants.userTripsJoinedField: tripsJoined,
      FirebaseConstants.userCreatedAtField: Timestamp.fromDate(createdAt),
      FirebaseConstants.userPreferredCurrencyField: preferredCurrency,
    };
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? nickname,
    String? email,
    String? photoUrl,
    UserAvatar? avatar,
    List<String>? tripsOwned,
    List<String>? tripsJoined,
    DateTime? createdAt,
    String? preferredCurrency,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      nickname: nickname ?? this.nickname,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      avatar: avatar ?? this.avatar,
      tripsOwned: tripsOwned ?? this.tripsOwned,
      tripsJoined: tripsJoined ?? this.tripsJoined,
      createdAt: createdAt ?? this.createdAt,
      preferredCurrency: preferredCurrency ?? this.preferredCurrency,
    );
  }
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
