import 'package:equatable/equatable.dart';

import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';

/// Trip snapshot passed from Home into the booking flow.
class RideBookingArgs extends Equatable {
  const RideBookingArgs({
    required this.pickup,
    required this.destination,
    required this.routePoints,
    required this.distanceMeters,
    required this.durationSeconds,
    this.stops = const [],
    this.preferredCategoryId,
    this.couponCode,
  });

  final PlaceLocation pickup;
  final PlaceLocation destination;
  final List<PlaceLocation> stops;
  final List<LatLng> routePoints;
  final int distanceMeters;
  final int durationSeconds;
  final String? preferredCategoryId;
  final String? couponCode;

  @override
  List<Object?> get props => [
        pickup,
        destination,
        stops,
        routePoints,
        distanceMeters,
        durationSeconds,
        preferredCategoryId,
        couponCode,
      ];
}
