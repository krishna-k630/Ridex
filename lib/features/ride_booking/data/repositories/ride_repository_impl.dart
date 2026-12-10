import '../../../../core/constants/app_constants.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../../home/domain/entities/vehicle_category.dart';
import '../../domain/entities/active_ride.dart';
import '../../domain/entities/cancellation_reason.dart';
import '../../domain/entities/fare_estimate.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/ride_lifecycle.dart';
import '../../domain/repositories/ride_repository.dart';
import '../../domain/services/ride_matching_service.dart';

class RideRepositoryImpl implements RideRepository {
  RideRepositoryImpl(this._matchingService);

  final RideMatchingService _matchingService;
  final Map<String, ActiveRide> _rides = {};

  @override
  Future<ActiveRide> createRideRequest({
    required PlaceLocation pickup,
    required PlaceLocation destination,
    required List<PlaceLocation> stops,
    required List<LatLng> routePoints,
    required VehicleCategory vehicle,
    required FareEstimate fare,
    required PaymentMethod paymentMethod,
  }) async {
    await Future<void>.delayed(AppConstants.mockNetworkDelay);
    final ActiveRide ride = ActiveRide(
      id: 'ride_${DateTime.now().millisecondsSinceEpoch}',
      pickup: pickup,
      destination: destination,
      stops: stops,
      routePoints: routePoints,
      vehicle: vehicle,
      fare: fare,
      paymentMethod: paymentMethod,
      status: RideLifecycleStatus.bookingConfirmed,
      createdAt: DateTime.now(),
    );
    _rides[ride.id] = ride;
    return ride;
  }

  @override
  Future<RideMatchResult> searchDriver(ActiveRide ride) {
    return _matchingService.findDriver(
      vehicle: ride.vehicle,
      pickup: ride.pickup.coordinates,
    );
  }

  @override
  Future<void> cancelSearch() => _matchingService.cancelSearch();

  @override
  Future<void> cancelRide({
    required String rideId,
    required CancellationReason reason,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final ActiveRide? existing = _rides[rideId];
    if (existing != null) {
      _rides[rideId] = existing.copyWith(
        status: RideLifecycleStatus.rideCancelled,
        clearDriver: true,
      );
    }
  }
}
