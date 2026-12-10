import '../../../home/domain/entities/vehicle_category.dart';
import '../entities/fare_estimate.dart';

abstract class FareRepository {
  Future<List<VehicleCategory>> getVehicleCategories();

  Future<List<FareEstimate>> estimateFares({
    required int distanceMeters,
    required int durationSeconds,
    String? couponCode,
  });

  Future<FareEstimate> estimateForVehicle({
    required String vehicleId,
    required int distanceMeters,
    required int durationSeconds,
    String? couponCode,
  });
}
