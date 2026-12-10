import '../../../home/domain/entities/vehicle_category.dart';

class VehiclePricingConfig {
  const VehiclePricingConfig({
    required this.vehicle,
    required this.baseFareInr,
    required this.perKmInr,
    required this.perMinuteInr,
    required this.bookingFeeInr,
    required this.minFareInr,
  });

  final VehicleCategory vehicle;
  final double baseFareInr;
  final double perKmInr;
  final double perMinuteInr;
  final double bookingFeeInr;
  final int minFareInr;
}

/// Mock pricing table until the real pricing backend is available.
abstract final class FarePricingMockDataSource {
  static const List<VehiclePricingConfig> pricing = [
    VehiclePricingConfig(
      vehicle: VehicleCategory(
        id: 'bike',
        name: 'Bike',
        description: 'Fast solo trips through traffic',
        etaMinutes: 3,
        capacity: 1,
        startingFareInr: 29,
        type: VehicleType.bike,
        isRecommended: true,
      ),
      baseFareInr: 18,
      perKmInr: 6.5,
      perMinuteInr: 0.8,
      bookingFeeInr: 5,
      minFareInr: 29,
    ),
    VehiclePricingConfig(
      vehicle: VehicleCategory(
        id: 'auto',
        name: 'Auto',
        description: 'Affordable shared-city hops',
        etaMinutes: 4,
        capacity: 3,
        startingFareInr: 49,
        type: VehicleType.auto,
      ),
      baseFareInr: 28,
      perKmInr: 11,
      perMinuteInr: 1.2,
      bookingFeeInr: 8,
      minFareInr: 49,
    ),
    VehiclePricingConfig(
      vehicle: VehicleCategory(
        id: 'mini_cab',
        name: 'Mini Cab',
        description: 'Compact AC hatch for daily rides',
        etaMinutes: 5,
        capacity: 4,
        startingFareInr: 89,
        type: VehicleType.miniCab,
      ),
      baseFareInr: 48,
      perKmInr: 14,
      perMinuteInr: 1.6,
      bookingFeeInr: 12,
      minFareInr: 89,
    ),
    VehiclePricingConfig(
      vehicle: VehicleCategory(
        id: 'sedan',
        name: 'Sedan',
        description: 'Comfortable sedan with extra space',
        etaMinutes: 6,
        capacity: 4,
        startingFareInr: 119,
        type: VehicleType.sedan,
        isRecommended: true,
      ),
      baseFareInr: 65,
      perKmInr: 18,
      perMinuteInr: 2.0,
      bookingFeeInr: 15,
      minFareInr: 119,
    ),
    VehiclePricingConfig(
      vehicle: VehicleCategory(
        id: 'suv',
        name: 'SUV',
        description: 'Spacious rides for family & luggage',
        etaMinutes: 7,
        capacity: 6,
        startingFareInr: 159,
        type: VehicleType.suv,
      ),
      baseFareInr: 85,
      perKmInr: 22,
      perMinuteInr: 2.4,
      bookingFeeInr: 20,
      minFareInr: 159,
    ),
  ];

  /// Demo coupon discounts (flat INR off).
  static int couponDiscountInr(String? code, int subtotal) {
    if (code == null || code.trim().isEmpty) return 0;
    final String normalized = code.trim().toUpperCase();
    final int discount = switch (normalized) {
      'RIDEX50' => 50,
      'BIKE20' => 20,
      'SAVE30' => 30,
      _ => 0,
    };
    if (discount <= 0) return 0;
    return discount.clamp(0, (subtotal * 0.4).round());
  }
}
