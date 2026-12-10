import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/features/ride_booking/data/datasources/fare_pricing_mock_datasource.dart';
import 'package:ridex_customer/features/ride_booking/domain/services/fare_calculator.dart';

void main() {
  const FareCalculator calculator = FareCalculator();

  test('calculates demo fare from distance and duration', () {
    final config = FarePricingMockDataSource.pricing
        .firstWhere((e) => e.vehicle.id == 'bike');

    final estimate = calculator.calculate(
      config: config,
      distanceMeters: 5000,
      durationSeconds: 900,
    );

    expect(estimate.isDemoPricing, isTrue);
    expect(estimate.totalInr, greaterThanOrEqualTo(config.minFareInr));
    expect(estimate.breakdown.baseFareInr, greaterThan(0));
    expect(estimate.breakdown.distanceChargeInr, greaterThan(0));
  });

  test('applies demo coupon discount', () {
    final config = FarePricingMockDataSource.pricing
        .firstWhere((e) => e.vehicle.id == 'sedan');

    final without = calculator.calculate(
      config: config,
      distanceMeters: 8000,
      durationSeconds: 1200,
    );
    final withCoupon = calculator.calculate(
      config: config,
      distanceMeters: 8000,
      durationSeconds: 1200,
      couponCode: 'RIDEX50',
    );

    expect(withCoupon.breakdown.discountInr, greaterThan(0));
    expect(withCoupon.totalInr, lessThan(without.totalInr));
  });
}
