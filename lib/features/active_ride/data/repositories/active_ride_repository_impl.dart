import '../../../../shared/models/lat_lng.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../../../ride_booking/domain/entities/cancellation_reason.dart';
import '../../../ride_booking/domain/repositories/ride_repository.dart';
import '../../domain/repositories/active_ride_repository.dart';
import '../datasources/active_ride_local_datasource.dart';

class ActiveRideRepositoryImpl
    implements ActiveRideRepository, ActiveRideActions {
  ActiveRideRepositoryImpl({
    required ActiveRideLocalDataSource local,
    required RideRepository rideRepository,
  })  : _local = local,
        _rideRepository = rideRepository;

  final ActiveRideLocalDataSource _local;
  final RideRepository _rideRepository;

  @override
  Future<void> persist(ActiveRide ride) => _local.saveActiveRide(ride);

  @override
  Future<ActiveRide?> restore() async {
    final snapshot = await _local.readActiveRide();
    return snapshot?.ride;
  }

  @override
  Future<void> clear() => _local.clearActiveRide();

  @override
  List<LatLng> approachPath({
    required LatLng driverStart,
    required LatLng pickup,
    required List<LatLng> tripRoute,
  }) {
    // Walk a subset of the real trip route toward pickup, prefixed with driver start.
    if (tripRoute.length < 2) {
      return [driverStart, pickup];
    }
    final int take = (tripRoute.length * 0.35).round().clamp(3, tripRoute.length);
    final List<LatLng> segment = tripRoute.take(take).toList();
    // Prefer ending near pickup.
    if (segment.last != pickup) {
      segment.add(pickup);
    }
    return [driverStart, ...segment];
  }

  @override
  Future<void> cancelRide({
    required String rideId,
    required CancellationReason reason,
  }) {
    return _rideRepository.cancelRide(rideId: rideId, reason: reason);
  }

  @override
  Future<void> confirmOtpVerified({required String rideId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }
}
