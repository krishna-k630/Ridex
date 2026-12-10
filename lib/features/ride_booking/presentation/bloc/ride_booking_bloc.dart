import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/map_camera.dart';
import '../../../../shared/models/place_location.dart';
import '../../domain/entities/active_ride.dart';
import '../../domain/entities/assigned_driver.dart';
import '../../domain/entities/cancellation_reason.dart';
import '../../domain/entities/fare_estimate.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/ride_booking_args.dart';
import '../../domain/entities/ride_lifecycle.dart';
import '../../domain/repositories/fare_repository.dart';
import '../../domain/repositories/ride_repository.dart';
import '../../domain/services/ride_matching_service.dart';

part 'ride_booking_event.dart';
part 'ride_booking_state.dart';

class RideBookingBloc extends Bloc<RideBookingEvent, RideBookingState> {
  RideBookingBloc({
    required FareRepository fareRepository,
    required RideRepository rideRepository,
  })  : _fareRepository = fareRepository,
        _rideRepository = rideRepository,
        super(const RideBookingState()) {
    on<RideBookingStarted>(_onStarted);
    on<RideBookingVehicleSelected>(_onVehicleSelected);
    on<RideBookingPaymentSelected>(_onPaymentSelected);
    on<RideBookingCouponApplied>(_onCouponApplied);
    on<RideBookingConfirmRequested>(_onConfirmRequested);
    on<RideBookingSearchStarted>(_onSearchStarted);
    on<RideBookingSearchRetried>(_onSearchRetried);
    on<RideBookingCancelSearchRequested>(_onCancelSearch);
    on<RideBookingCancelRideRequested>(_onCancelRide);
    on<RideBookingCameraMoved>(_onCameraMoved);
    on<RideBookingResetRequested>(_onReset);
  }

  final FareRepository _fareRepository;
  final RideRepository _rideRepository;
  bool _confirmInFlight = false;

  Future<void> _onStarted(
    RideBookingStarted event,
    Emitter<RideBookingState> emit,
  ) async {
    final RideBookingArgs args = event.args;
    if (args.routePoints.length < 2 || args.distanceMeters <= 0) {
      emit(
        state.copyWith(
          status: RideLifecycleStatus.error,
          message:
              'Road route unavailable. Return to Home and select locations again.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: RideLifecycleStatus.fareLoading,
        pickup: args.pickup,
        destination: args.destination,
        stops: args.stops,
        routePoints: args.routePoints,
        distanceMeters: args.distanceMeters,
        durationSeconds: args.durationSeconds,
        couponCode: args.couponCode,
        paymentMethod: PaymentMethod.cash,
        camera: MapCamera(
          center: _boundsCenter(args.routePoints),
          zoom: 12.6,
        ),
        clearRide: true,
        clearDriver: true,
        clearMessage: true,
      ),
    );

    try {
      final List<FareEstimate> estimates = await _fareRepository.estimateFares(
        distanceMeters: args.distanceMeters,
        durationSeconds: args.durationSeconds,
        couponCode: args.couponCode,
      );

      FareEstimate? preferred;
      if (args.preferredCategoryId != null) {
        for (final FareEstimate e in estimates) {
          if (e.vehicle.id == args.preferredCategoryId) {
            preferred = e;
            break;
          }
        }
      }
      preferred ??= estimates.firstWhere(
        (e) => e.vehicle.isRecommended,
        orElse: () => estimates.first,
      );

      emit(
        state.copyWith(
          status: RideLifecycleStatus.vehicleSelected,
          fareEstimates: estimates,
          selectedFare: preferred,
          selectedVehicleId: preferred.vehicle.id,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: RideLifecycleStatus.error,
          message: failure.message,
        ),
      );
    }
  }

  void _onVehicleSelected(
    RideBookingVehicleSelected event,
    Emitter<RideBookingState> emit,
  ) {
    emit(
      state.copyWith(
        status: RideLifecycleStatus.vehicleSelected,
        selectedFare: event.estimate,
        selectedVehicleId: event.estimate.vehicle.id,
        clearMessage: true,
      ),
    );
  }

  void _onPaymentSelected(
    RideBookingPaymentSelected event,
    Emitter<RideBookingState> emit,
  ) {
    emit(state.copyWith(paymentMethod: event.method));
  }

  Future<void> _onCouponApplied(
    RideBookingCouponApplied event,
    Emitter<RideBookingState> emit,
  ) async {
    final int? distance = state.distanceMeters;
    final int? duration = state.durationSeconds;
    if (distance == null || duration == null) return;

    emit(state.copyWith(status: RideLifecycleStatus.fareLoading));
    try {
      final List<FareEstimate> estimates = await _fareRepository.estimateFares(
        distanceMeters: distance,
        durationSeconds: duration,
        couponCode: event.code,
      );
      final String? selectedId = state.selectedVehicleId;
      final FareEstimate selected = estimates.firstWhere(
        (e) => e.vehicle.id == selectedId,
        orElse: () => estimates.first,
      );
      emit(
        state.copyWith(
          status: RideLifecycleStatus.vehicleSelected,
          fareEstimates: estimates,
          selectedFare: selected,
          selectedVehicleId: selected.vehicle.id,
          couponCode: event.code,
          message: event.code.trim().isEmpty
              ? null
              : 'Demo coupon applied (simulated discount)',
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: RideLifecycleStatus.vehicleSelected,
          message: failure.message,
        ),
      );
    }
  }

  Future<void> _onConfirmRequested(
    RideBookingConfirmRequested event,
    Emitter<RideBookingState> emit,
  ) async {
    if (_confirmInFlight) return;
    final FareEstimate? fare = state.selectedFare;
    final PlaceLocation? pickup = state.pickup;
    final PlaceLocation? destination = state.destination;
    if (fare == null || pickup == null || destination == null) {
      emit(state.copyWith(message: 'Select a vehicle to continue.'));
      return;
    }

    _confirmInFlight = true;
    emit(
      state.copyWith(
        status: RideLifecycleStatus.bookingConfirmed,
        confirming: true,
        clearMessage: true,
      ),
    );

    try {
      final ActiveRide ride = await _rideRepository.createRideRequest(
        pickup: pickup,
        destination: destination,
        stops: state.stops,
        routePoints: state.routePoints,
        vehicle: fare.vehicle,
        fare: fare,
        paymentMethod: state.paymentMethod,
      );
      emit(
        state.copyWith(
          activeRide: ride,
          confirming: false,
          status: RideLifecycleStatus.searchingDriver,
        ),
      );
      add(const RideBookingSearchStarted());
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          confirming: false,
          status: RideLifecycleStatus.vehicleSelected,
          message: failure.message,
        ),
      );
    } finally {
      _confirmInFlight = false;
    }
  }

  Future<void> _onSearchStarted(
    RideBookingSearchStarted event,
    Emitter<RideBookingState> emit,
  ) async {
    final ActiveRide? ride = state.activeRide;
    if (ride == null) return;

    emit(
      state.copyWith(
        status: RideLifecycleStatus.searchingDriver,
        clearDriver: true,
        clearMessage: true,
      ),
    );

    final RideMatchResult result = await _rideRepository.searchDriver(ride);
    switch (result.outcome) {
      case RideMatchOutcome.assigned:
        final AssignedDriver driver = result.driver!;
        emit(
          state.copyWith(
            status: RideLifecycleStatus.driverAssigned,
            driver: driver,
            activeRide: ride.copyWith(
              status: RideLifecycleStatus.driverAssigned,
              driver: driver,
            ),
            camera: MapCamera(center: driver.coordinates, zoom: 14.5),
          ),
        );
      case RideMatchOutcome.timedOut:
        emit(
          state.copyWith(
            status: RideLifecycleStatus.requestTimedOut,
            message: result.message,
          ),
        );
      case RideMatchOutcome.noDrivers:
        emit(
          state.copyWith(
            status: RideLifecycleStatus.noDriversAvailable,
            message: result.message,
          ),
        );
    }
  }

  Future<void> _onSearchRetried(
    RideBookingSearchRetried event,
    Emitter<RideBookingState> emit,
  ) async {
    if (state.activeRide == null) return;
    add(const RideBookingSearchStarted());
  }

  Future<void> _onCancelSearch(
    RideBookingCancelSearchRequested event,
    Emitter<RideBookingState> emit,
  ) async {
    await _rideRepository.cancelSearch();
    emit(
      state.copyWith(
        status: RideLifecycleStatus.rideCancelled,
        message: 'Booking cancelled',
      ),
    );
  }

  Future<void> _onCancelRide(
    RideBookingCancelRideRequested event,
    Emitter<RideBookingState> emit,
  ) async {
    final String? rideId = state.activeRide?.id;
    if (rideId != null) {
      await _rideRepository.cancelRide(rideId: rideId, reason: event.reason);
    }
    await _rideRepository.cancelSearch();
    emit(
      state.copyWith(
        status: RideLifecycleStatus.rideCancelled,
        clearDriver: true,
        message: 'Ride cancelled · ${event.reason.label}',
      ),
    );
  }

  void _onCameraMoved(
    RideBookingCameraMoved event,
    Emitter<RideBookingState> emit,
  ) {
    emit(state.copyWith(camera: event.camera));
  }

  void _onReset(RideBookingResetRequested event, Emitter<RideBookingState> emit) {
    _confirmInFlight = false;
    emit(const RideBookingState());
  }

  LatLng _boundsCenter(List<LatLng> points) {
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    for (final LatLng p in points) {
      minLat = minLat < p.latitude ? minLat : p.latitude;
      maxLat = maxLat > p.latitude ? maxLat : p.latitude;
      minLng = minLng < p.longitude ? minLng : p.longitude;
      maxLng = maxLng > p.longitude ? maxLng : p.longitude;
    }
    return LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
  }
}
