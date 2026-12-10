import '../../../ride_booking/domain/entities/active_ride.dart';
import '../../../ride_booking/domain/entities/cancellation_reason.dart';
import '../../../../shared/models/lat_lng.dart';

abstract class ActiveRideRepository {
  Future<void> persist(ActiveRide ride);

  Future<ActiveRide?> restore();

  Future<void> clear();

  /// Builds a short approach path from driver start toward pickup along trip route.
  List<LatLng> approachPath({
    required LatLng driverStart,
    required LatLng pickup,
    required List<LatLng> tripRoute,
  });
}

abstract class ActiveRideActions {
  Future<void> cancelRide({
    required String rideId,
    required CancellationReason reason,
  });

  Future<void> confirmOtpVerified({required String rideId});
}
