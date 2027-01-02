class FirebaseConstants {
  FirebaseConstants._();

  // Collections
  static const String usersCollection = 'users';
  static const String publicProfilesCollection = 'publicProfiles';
  static const String usernamesCollection = 'usernames';
  static const String tripsCollection = 'trips';
  static const String daysCollection = 'days';
  static const String activitiesCollection = 'activities';
  static const String expensesCollection = 'expenses';
  static const String checklistCollection = 'checklist';
  static const String filesCollection = 'files';
  static const String placesCollection = 'places';
  static const settlementsCollection = 'settlements';
  static const String sharedItinerariesCollection = 'sharedItineraries';
  static const String tripSharesCollection = 'tripShares';
  static const String savedItinerariesCollection = 'savedItineraries';

  // Storage Paths
  static const String tripCoverImages = 'trip_covers';
  static const String activityImages = 'activity_images';
  static const String userProfiles = 'user_profiles';
  static const String tripFiles = 'trip_files';

  // Fields - User
  static const String userIdField = 'id';
  static const String userNameField = 'name';
  static const String userNicknameField = 'nickname';
  static const String userEmailField = 'email';
  static const String userPhotoUrlField = 'photoUrl';
  static const String userTripsOwnedField = 'tripsOwned';
  static const String userTripsJoinedField = 'tripsJoined';
  static const String userCreatedAtField = 'createdAt';
  static const userPreferredCurrencyField = 'preferredCurrency';
  static const userAvatarField = 'avatar';

  // Fields - Trip
  static const String tripIdField = 'id';
  static const String tripNameField = 'name';
  static const String tripDestinationField = 'destination';
  static const String tripCountryCodeField = 'countryCode';
  static const String tripStartDateField = 'startDate';
  static const String tripEndDateField = 'endDate';
  static const String tripOwnerIdField = 'ownerId';
  static const String tripMembersField = 'members';
  static const String tripCohostIdsField = 'cohostIds';
  static const String tripInviteCodeField = 'inviteCode';
  static const String tripCoverImageField = 'coverImage';
  static const String tripCreatedAtField = 'createdAt';
  static const String tripShareIdField = 'shareId';

  // Fields - Activity
  static const String activityTripIdField = 'tripId';
  static const String activityDayIdField = 'dayId';
  static const String activityTypeField = 'type';
  static const String activityTimeField = 'time';
  static const String activityOrderIndexField = 'orderIndex';
  static const String activityIsCompletedField = 'isCompleted';
  static const String activityCreatedByField = 'createdBy';
}
