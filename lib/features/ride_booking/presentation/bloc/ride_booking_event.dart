part of 'ride_booking_bloc.dart';

sealed class RideBookingEvent extends Equatable {
  const RideBookingEvent();

  @override
  List<Object?> get props => [];
}

class RideBookingStarted extends RideBookingEvent {
  const RideBookingStarted(this.args);

  final RideBookingArgs args;

  @override
  List<Object?> get props => [args];
}

class RideBookingVehicleSelected extends RideBookingEvent {
  const RideBookingVehicleSelected(this.estimate);

  final FareEstimate estimate;

  @override
  List<Object?> get props => [estimate];
}

class RideBookingPaymentSelected extends RideBookingEvent {
  const RideBookingPaymentSelected(this.method);

  final PaymentMethod method;

  @override
  List<Object?> get props => [method];
}

class RideBookingCouponApplied extends RideBookingEvent {
  const RideBookingCouponApplied(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

class RideBookingConfirmRequested extends RideBookingEvent {
  const RideBookingConfirmRequested();
}

class RideBookingSearchStarted extends RideBookingEvent {
  const RideBookingSearchStarted();
}

class RideBookingSearchRetried extends RideBookingEvent {
  const RideBookingSearchRetried();
}

class RideBookingCancelSearchRequested extends RideBookingEvent {
  const RideBookingCancelSearchRequested();
}

class RideBookingCancelRideRequested extends RideBookingEvent {
  const RideBookingCancelRideRequested(this.reason);

  final CancellationReason reason;

  @override
  List<Object?> get props => [reason];
}

class RideBookingCameraMoved extends RideBookingEvent {
  const RideBookingCameraMoved(this.camera);

  final MapCamera camera;

  @override
  List<Object?> get props => [camera];
}

class RideBookingResetRequested extends RideBookingEvent {
  const RideBookingResetRequested();
}
