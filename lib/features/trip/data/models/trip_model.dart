import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/trip_entity.dart';
import 'member_model.dart';
import '../../../../core/constants/firebase_constants.dart';

class TripModel extends TripEntity {
  const TripModel({
    required super.id,
    required super.name,
    required super.destination,
    super.countryCode,
    required super.startDate,
    required super.endDate,
    required super.ownerId,
    required super.members,
    required super.inviteCode,
    super.coverImage,
    required super.createdAt,
    super.shareId,
  });

  factory TripModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TripModel.fromMap(data, id: doc.id);
  }

  factory TripModel.fromMap(Map<String, dynamic> data, {String? id}) {
    return TripModel(
      id: id ?? data[FirebaseConstants.tripIdField] as String,
      name: data[FirebaseConstants.tripNameField] as String,
      destination: data[FirebaseConstants.tripDestinationField] as String,
      countryCode: data[FirebaseConstants.tripCountryCodeField] as String?,
      startDate: _asDateTime(data[FirebaseConstants.tripStartDateField])!,
      endDate: _asDateTime(data[FirebaseConstants.tripEndDateField])!,
      ownerId: data[FirebaseConstants.tripOwnerIdField] as String,
      members: (data[FirebaseConstants.tripMembersField] as List)
          .map((m) => MemberModel.fromMap(Map<String, dynamic>.from(m as Map)))
          .toList(),
      inviteCode: data[FirebaseConstants.tripInviteCodeField] as String,
      coverImage: data[FirebaseConstants.tripCoverImageField] as String?,
      createdAt: _asDateTime(data[FirebaseConstants.tripCreatedAtField])!,
      shareId: data[FirebaseConstants.tripShareIdField] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => toMap();

  Map<String, dynamic> toMap() {
    return {
      FirebaseConstants.tripIdField: id,
      FirebaseConstants.tripNameField: name,
      FirebaseConstants.tripDestinationField: destination,
      if (countryCode != null)
        FirebaseConstants.tripCountryCodeField: countryCode,
      FirebaseConstants.tripStartDateField: Timestamp.fromDate(startDate),
      FirebaseConstants.tripEndDateField: Timestamp.fromDate(endDate),
      FirebaseConstants.tripOwnerIdField: ownerId,
      FirebaseConstants.tripMembersField:
          members.map((m) => (m as MemberModel).toMap()).toList(),
      'memberIds': members.map((m) => m.userId).toList(),
      FirebaseConstants.tripCohostIdsField: members
          .where((m) => m.role == 'cohost')
          .map((m) => m.userId)
          .toList(),
      FirebaseConstants.tripInviteCodeField: inviteCode,
      FirebaseConstants.tripCoverImageField: coverImage,
      FirebaseConstants.tripCreatedAtField: Timestamp.fromDate(createdAt),
      if (shareId != null) FirebaseConstants.tripShareIdField: shareId,
    };
  }

  TripModel copyWith({
    String? id,
    String? name,
    String? destination,
    String? countryCode,
    DateTime? startDate,
    DateTime? endDate,
    String? ownerId,
    List<MemberEntity>? members,
    String? inviteCode,
    String? coverImage,
    DateTime? createdAt,
    String? shareId,
  }) {
    return TripModel(
      id: id ?? this.id,
      name: name ?? this.name,
      destination: destination ?? this.destination,
      countryCode: countryCode ?? this.countryCode,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      ownerId: ownerId ?? this.ownerId,
      members: members ?? this.members,
      inviteCode: inviteCode ?? this.inviteCode,
      coverImage: coverImage ?? this.coverImage,
      createdAt: createdAt ?? this.createdAt,
      shareId: shareId ?? this.shareId,
    );
  }
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
