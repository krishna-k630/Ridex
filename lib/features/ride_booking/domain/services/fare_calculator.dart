import '../entities/fare_estimate.dart';
import '../../data/datasources/fare_pricing_mock_datasource.dart';

class FareCalculator {
  const FareCalculator();

  FareEstimate calculate({
    required VehiclePricingConfig config,
    required int distanceMeters,
    required int durationSeconds,
    String? couponCode,
  }) {
    final double km = distanceMeters / 1000.0;
    final double minutes = durationSeconds / 60.0;

    final int base = config.baseFareInr.round();
    final int distanceCharge = (km * config.perKmInr).round();
    final int timeCharge = (minutes * config.perMinuteInr).round();
    final int bookingFee = config.bookingFeeInr.round();

    final int subtotal = base + distanceCharge + timeCharge + bookingFee;
    final int discount =
        FarePricingMockDataSource.couponDiscountInr(couponCode, subtotal);
    final int taxable = (subtotal - discount).clamp(0, 999999);
    final int taxes = (taxable * 0.05).round(); // simulated 5% GST demo
    final int total = (taxable + taxes).clamp(config.minFareInr, 99999);

    return FareEstimate(
      vehicle: config.vehicle,
      breakdown: FareBreakdown(
        baseFareInr: base,
        distanceChargeInr: distanceCharge,
        timeChargeInr: timeCharge,
        bookingFeeInr: bookingFee,
        discountInr: discount,
        taxesInr: taxes,
        totalInr: total,
      ),
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      etaMinutes: config.vehicle.etaMinutes,
      couponCode: couponCode,
      isDemoPricing: true,
    );
  }
}
