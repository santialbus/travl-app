class PassportStamp {
  final String countryCode;
  final String countryName;
  final DateTime firstVisitDate;
  final int visitCount;

  const PassportStamp({
    required this.countryCode,
    required this.countryName,
    required this.firstVisitDate,
    required this.visitCount,
  });

  bool get hasMultipleVisits => visitCount > 1;
}
