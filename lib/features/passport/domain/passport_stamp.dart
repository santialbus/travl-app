class PassportStamp {
  final String countryCode;

  /// Stored destination country name, used when [countryCode] is unknown.
  final String fallbackName;
  final DateTime firstVisitDate;
  final int visitCount;

  const PassportStamp({
    required this.countryCode,
    required this.fallbackName,
    required this.firstVisitDate,
    required this.visitCount,
  });

  bool get hasMultipleVisits => visitCount > 1;
}
