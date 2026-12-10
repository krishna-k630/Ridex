part of 'fare_bloc.dart';

sealed class FareEvent extends Equatable {
  const FareEvent();

  @override
  List<Object?> get props => [];
}

class FareEstimatesRequested extends FareEvent {
  const FareEstimatesRequested({
    required this.distanceMeters,
    required this.durationSeconds,
    this.couponCode,
  });

  final int distanceMeters;
  final int durationSeconds;
  final String? couponCode;

  @override
  List<Object?> get props => [distanceMeters, durationSeconds, couponCode];
}

class FareCouponApplied extends FareEvent {
  const FareCouponApplied(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}
