class PassportStamp {
  final String countryCode;
  final String countryName;
  final String city;
  final DateTime firstVisitDate;
  final int visitCount;

  const PassportStamp({
    required this.countryCode,
    required this.countryName,
    required this.city,
    required this.firstVisitDate,
    required this.visitCount,
  });

  bool get hasMultipleVisits => visitCount > 1;
}
