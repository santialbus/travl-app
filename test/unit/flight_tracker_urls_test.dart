import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/utils/flight_tracker_urls.dart';

void main() {
  group('FlightTrackerUrls', () {
    test('normalizes flight numbers by stripping spaces and hyphens', () {
      expect(FlightTrackerUrls.normalize('IB6251'), 'ib6251');
      expect(FlightTrackerUrls.normalize('IB 6251'), 'ib6251');
      expect(FlightTrackerUrls.normalize('IB-6251'), 'ib6251');
      expect(FlightTrackerUrls.normalize(' ib-6251 '), 'ib6251');
    });

    test('builds the official FlightRadar24 flight-number path', () {
      expect(
        FlightTrackerUrls.flightRadar24('IB6251'),
        'https://www.flightradar24.com/data/flights/ib6251',
      );
      expect(
        FlightTrackerUrls.flightRadar24('IB-6251'),
        'https://www.flightradar24.com/data/flights/ib6251',
      );
    });

    test('keeps FlightAware and Google Flights on their flight-number URLs', () {
      expect(
        FlightTrackerUrls.flightAware('IB 6251'),
        'https://www.flightaware.com/live/flight/IB6251',
      );
      expect(
        FlightTrackerUrls.googleFlights('IB-6251'),
        'https://www.google.com/travel/flights?q=IB6251',
      );
    });
  });
}
