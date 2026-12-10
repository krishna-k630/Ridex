import '../../../../shared/models/lat_lng.dart';
import '../../../home/domain/entities/vehicle_category.dart';
import '../entities/assigned_driver.dart';

enum RideMatchOutcome { assigned, timedOut, noDrivers }

class RideMatchResult {
  const RideMatchResult._({
    required this.outcome,
    this.driver,
    this.message,
  });

  const RideMatchResult.assigned(AssignedDriver driver)
      : this._(outcome: RideMatchOutcome.assigned, driver: driver);

  const RideMatchResult.timedOut([String? message])
      : this._(
          outcome: RideMatchOutcome.timedOut,
          message: message ?? 'No captains responded in time.',
        );

  const RideMatchResult.noDrivers([String? message])
      : this._(
          outcome: RideMatchOutcome.noDrivers,
          message: message ?? 'No demo captains available nearby.',
        );

  final RideMatchOutcome outcome;
  final AssignedDriver? driver;
  final String? message;
}

abstract class RideMatchingService {
  /// Simulated captain matching. Never represents real available drivers.
  Future<RideMatchResult> findDriver({
    required VehicleCategory vehicle,
    required LatLng pickup,
    Duration timeout = const Duration(seconds: 12),
  });

  Future<void> cancelSearch();
}
