/// Splits a stored destination such as `"Lisbon, Portugal"` into city and country.
class DestinationParts {
  final String city;
  final String countryName;

  const DestinationParts({
    required this.city,
    required this.countryName,
  });

  factory DestinationParts.parse(String destination) {
    final parts = destination
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      final fallback = destination.trim();
      return DestinationParts(city: fallback, countryName: fallback);
    }
    if (parts.length == 1) {
      return DestinationParts(city: parts.first, countryName: parts.first);
    }
    return DestinationParts(city: parts.first, countryName: parts.last);
  }
}
