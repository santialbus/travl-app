class RouteConstants {
  RouteConstants._();

  // Routes
  static const String splash = '/';
  static const String auth = '/auth';
  static const String home = '/home';
  static const String createTrip = '/create-trip';
  static const String tripDashboard = '/trip/:tripId';
  static const String activityDetail = '/trip/:tripId/activity/:activityId';
  static const String qrScanner = '/qr-scanner';
  static const String notifications = '/notifications';
  static const String shareItinerary = '/share/:shareId';
  static const String sharePreview = '/trip/:tripId/share-preview';
}
