import 'package:equatable/equatable.dart';

import '../../../home/domain/entities/vehicle_category.dart';

class FareBreakdown extends Equatable {
  const FareBreakdown({
    required this.baseFareInr,
    required this.distanceChargeInr,
    required this.timeChargeInr,
    required this.bookingFeeInr,
    required this.discountInr,
    required this.taxesInr,
    required this.totalInr,
  });

  final int baseFareInr;
  final int distanceChargeInr;
  final int timeChargeInr;
  final int bookingFeeInr;
  final int discountInr;
  final int taxesInr;
  final int totalInr;

  @override
  List<Object?> get props => [
        baseFareInr,
        distanceChargeInr,
        timeChargeInr,
        bookingFeeInr,
        discountInr,
        taxesInr,
        totalInr,
      ];
}

class FareEstimate extends Equatable {
  const FareEstimate({
    required this.vehicle,
    required this.breakdown,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.etaMinutes,
    this.couponCode,
    this.isDemoPricing = true,
  });

  final VehicleCategory vehicle;
  final FareBreakdown breakdown;
  final int distanceMeters;
  final int durationSeconds;
  final int etaMinutes;
  final String? couponCode;
  final bool isDemoPricing;

  int get totalInr => breakdown.totalInr;

  String get distanceLabel {
    if (distanceMeters < 1000) return '$distanceMeters m';
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  String get durationLabel {
    final int minutes = (durationSeconds / 60).round().clamp(1, 9999);
    return '$minutes min';
  }

  @override
  List<Object?> get props => [
        vehicle,
        breakdown,
        distanceMeters,
        durationSeconds,
        etaMinutes,
        couponCode,
        isDemoPricing,
      ];
}
