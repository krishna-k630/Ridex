import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../../home/domain/entities/vehicle_category.dart';
import '../entities/active_ride.dart';
import '../entities/cancellation_reason.dart';
import '../entities/fare_estimate.dart';
import '../entities/payment_method.dart';
import '../services/ride_matching_service.dart';

abstract class RideRepository {
  Future<ActiveRide> createRideRequest({
    required PlaceLocation pickup,
    required PlaceLocation destination,
    required List<PlaceLocation> stops,
    required List<LatLng> routePoints,
    required VehicleCategory vehicle,
    required FareEstimate fare,
    required PaymentMethod paymentMethod,
  });

  Future<RideMatchResult> searchDriver(ActiveRide ride);

  Future<void> cancelSearch();

  Future<void> cancelRide({
    required String rideId,
    required CancellationReason reason,
  });
}
