part of 'fare_bloc.dart';

enum FareStatus { initial, loading, ready, failure }

class FareState extends Equatable {
  const FareState({
    this.status = FareStatus.initial,
    this.estimates = const [],
    this.couponCode,
    this.distanceMeters,
    this.durationSeconds,
    this.message,
  });

  final FareStatus status;
  final List<FareEstimate> estimates;
  final String? couponCode;
  final int? distanceMeters;
  final int? durationSeconds;
  final String? message;

  FareState copyWith({
    FareStatus? status,
    List<FareEstimate>? estimates,
    String? couponCode,
    int? distanceMeters,
    int? durationSeconds,
    String? message,
    bool clearMessage = false,
    bool clearCoupon = false,
  }) {
    return FareState(
      status: status ?? this.status,
      estimates: estimates ?? this.estimates,
      couponCode: clearCoupon ? null : (couponCode ?? this.couponCode),
      distanceMeters: distanceMeters ?? this.distanceMeters,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [
        status,
        estimates,
        couponCode,
        distanceMeters,
        durationSeconds,
        message,
      ];
}
