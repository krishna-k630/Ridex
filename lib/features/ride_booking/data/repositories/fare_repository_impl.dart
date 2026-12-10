import '../../../../core/errors/failures.dart';
import '../../../home/domain/entities/vehicle_category.dart';
import '../../domain/entities/fare_estimate.dart';
import '../../domain/repositories/fare_repository.dart';
import '../../domain/services/fare_calculator.dart';
import '../datasources/fare_pricing_mock_datasource.dart';

class FareRepositoryImpl implements FareRepository {
  FareRepositoryImpl({FareCalculator calculator = const FareCalculator()})
      : _calculator = calculator;

  final FareCalculator _calculator;

  @override
  Future<List<VehicleCategory>> getVehicleCategories() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return FarePricingMockDataSource.pricing.map((e) => e.vehicle).toList();
  }

  @override
  Future<List<FareEstimate>> estimateFares({
    required int distanceMeters,
    required int durationSeconds,
    String? couponCode,
  }) async {
    if (distanceMeters <= 0) {
      throw const ServerFailure('Route distance is required for fare estimate.');
    }
    await Future<void>.delayed(const Duration(milliseconds: 280));
    return FarePricingMockDataSource.pricing
        .map(
          (config) => _calculator.calculate(
            config: config,
            distanceMeters: distanceMeters,
            durationSeconds: durationSeconds,
            couponCode: couponCode,
          ),
        )
        .toList();
  }

  @override
  Future<FareEstimate> estimateForVehicle({
    required String vehicleId,
    required int distanceMeters,
    required int durationSeconds,
    String? couponCode,
  }) async {
    final VehiclePricingConfig config = FarePricingMockDataSource.pricing
        .firstWhere(
      (e) => e.vehicle.id == vehicleId,
      orElse: () => throw const ServerFailure('Unknown vehicle category.'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return _calculator.calculate(
      config: config,
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      couponCode: couponCode,
    );
  }
}
