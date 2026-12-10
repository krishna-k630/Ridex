import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/features/active_ride/presentation/bloc/ride_bloc.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/ride_lifecycle.dart';
import 'package:ridex_customer/shared/models/lat_lng.dart';

void main() {
  const List<LatLng> trip = <LatLng>[
    LatLng(17.44, 78.38),
    LatLng(17.45, 78.39),
  ];
  const List<LatLng> approach = <LatLng>[
    LatLng(17.43, 78.37),
    LatLng(17.44, 78.38),
  ];

  test('backend order route is never drawn as the approach leg', () {
    const RideState s = RideState(
      status: RideLifecycleStatus.captainApproaching,
      tripRoute: trip,
      usesBackendRoute: true,
    );
    expect(s.activePolyline, isEmpty);
  });

  test('approach shows the captain → pickup route once fetched', () {
    const RideState s = RideState(
      status: RideLifecycleStatus.captainApproaching,
      tripRoute: trip,
      approachRoute: approach,
      usesBackendRoute: true,
    );
    expect(s.activePolyline, approach);
  });

  test('trip stage shows the trip route', () {
    const RideState s = RideState(
      status: RideLifecycleStatus.rideInProgress,
      tripRoute: trip,
      approachRoute: approach,
      usesBackendRoute: true,
    );
    expect(s.activePolyline, trip);
  });

  test('demo without backend route keeps the local trip route', () {
    const RideState s = RideState(
      status: RideLifecycleStatus.captainApproaching,
      tripRoute: trip,
    );
    expect(s.activePolyline, trip);
  });
}
