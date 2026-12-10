import 'dart:async';
import 'dart:developer' as developer;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/constants/hyderabad_mock_data.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../services/location/generate_route_service.dart';
import '../../../../services/realtime/realtime_events.dart';
import '../../../../services/realtime/realtime_service.dart';
import '../../../../services/realtime/socket_realtime_service.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../../../ride_booking/domain/entities/assigned_driver.dart';
import '../../../ride_booking/domain/entities/fare_estimate.dart';
import '../../../ride_booking/domain/entities/payment_method.dart';
import '../../../ride_booking/domain/entities/ride_lifecycle.dart';
import '../../../ride_booking/domain/entities/route_info.dart';
import '../../domain/entities/vehicle_category.dart';

enum PartnerAvailabilityStatus {
  /// Live backend off — hide the home CTA.
  hidden,

  /// Connecting / joining the order room.
  checking,

  /// Order room joined; partner may accept / track.
  available,

  /// Partner GPS (`location:update`) received — definitely online.
  online,

  /// Socket/join failed.
  unavailable,
}

class PartnerAvailabilityState extends Equatable {
  const PartnerAvailabilityState({
    this.status = PartnerAvailabilityStatus.hidden,
    this.orderId,
    this.lastPartnerCoordinates,
    this.message,
  });

  final PartnerAvailabilityStatus status;
  final String? orderId;
  final LatLng? lastPartnerCoordinates;
  final String? message;

  bool get showAcceptButton =>
      status == PartnerAvailabilityStatus.available ||
      status == PartnerAvailabilityStatus.online;

  String get ctaLabel {
    switch (status) {
      case PartnerAvailabilityStatus.online:
        return 'Partner online — Accept ride';
      case PartnerAvailabilityStatus.available:
        return 'Partner available — Accept ride';
      case PartnerAvailabilityStatus.checking:
        return 'Looking for partner…';
      case PartnerAvailabilityStatus.unavailable:
        return 'Partner unavailable';
      case PartnerAvailabilityStatus.hidden:
        return '';
    }
  }

  PartnerAvailabilityState copyWith({
    PartnerAvailabilityStatus? status,
    String? orderId,
    LatLng? lastPartnerCoordinates,
    String? message,
    bool clearMessage = false,
  }) {
    return PartnerAvailabilityState(
      status: status ?? this.status,
      orderId: orderId ?? this.orderId,
      lastPartnerCoordinates:
          lastPartnerCoordinates ?? this.lastPartnerCoordinates,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [status, orderId, lastPartnerCoordinates, message];
}

/// Watches the live order room so Home can show Accept ride when a partner is up.
class PartnerAvailabilityCubit extends Cubit<PartnerAvailabilityState> {
  PartnerAvailabilityCubit({
    required RealtimeService realtime,
    required GenerateRouteService generateRouteService,
  })  : _realtime = realtime,
        _generateRoute = generateRouteService,
        super(const PartnerAvailabilityState());

  final RealtimeService _realtime;
  final GenerateRouteService _generateRoute;

  StreamSubscription<DriverLocationUpdate>? _locationSub;
  StreamSubscription<RideRealtimeEvent>? _eventSub;
  StreamSubscription<RealtimeConnectionStatus>? _statusSub;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    AppLogger.i('Partner', 'start() — watching live partner availability');

    if (!EnvConfig.hasLiveSocket || _realtime is! SocketRealtimeService) {
      AppLogger.i(
        'Partner',
        'hidden (hasLiveSocket=${EnvConfig.hasLiveSocket} realtime=${_realtime.runtimeType})',
      );
      emit(const PartnerAvailabilityState(
        status: PartnerAvailabilityStatus.hidden,
      ));
      return;
    }

    final String orderId = EnvConfig.backendOrderId;
    AppLogger.i('Partner', 'checking orderId=$orderId');
    emit(
      PartnerAvailabilityState(
        status: PartnerAvailabilityStatus.checking,
        orderId: orderId,
        message: 'Connecting to partner room…',
      ),
    );

    _statusSub = _realtime.connectionStatus.listen((status) {
      AppLogger.i('Partner', 'connectionStatus=$status');
      if (status == RealtimeConnectionStatus.disconnected &&
          state.showAcceptButton) {
        emit(
          state.copyWith(
            status: PartnerAvailabilityStatus.unavailable,
            message: 'Disconnected from partner room',
          ),
        );
      }
    });

    _locationSub = _realtime.driverLocations.listen((update) {
      final String remote = update.rideId;
      if (remote.isNotEmpty &&
          remote != orderId &&
          remote != EnvConfig.backendOrderId) {
        AppLogger.i('Partner', 'ignore location for other rideId=$remote');
        return;
      }
      AppLogger.i(
        'Partner',
        'ONLINE via GPS lat=${update.coordinates.latitude} '
        'lng=${update.coordinates.longitude} rideId=${update.rideId}',
      );
      emit(
        state.copyWith(
          status: PartnerAvailabilityStatus.online,
          lastPartnerCoordinates: update.coordinates,
          message: 'Partner is online and sharing location',
        ),
      );
    });

    _eventSub = _realtime.rideEvents.listen((event) {
      final String name = event.name;
      AppLogger.i('Partner', 'rideEvent=$name');
      if (name == RealtimeEventNames.rideAssigned ||
          name == 'partner:online' ||
          name == 'partner:available' ||
          name == 'partner:accepted') {
        AppLogger.i('Partner', 'ONLINE via event=$name');
        emit(
          state.copyWith(
            status: PartnerAvailabilityStatus.online,
            message: 'Partner is online',
          ),
        );
      }
    });

    try {
      await _realtime.connect(authToken: EnvConfig.backendCustomerId);
      await _realtime.joinRideRoom(orderId);
      if (state.status != PartnerAvailabilityStatus.online) {
        AppLogger.i('Partner', 'AVAILABLE — room joined, waiting for GPS');
        emit(
          state.copyWith(
            status: PartnerAvailabilityStatus.available,
            orderId: orderId,
            message: 'Live order room ready',
            clearMessage: false,
          ),
        );
      }
    } catch (error, stack) {
      AppLogger.e('Partner', 'connect/join failed', error);
      developer.log(
        'partner availability connect failed',
        name: 'PartnerAvailabilityCubit',
        error: error,
        stackTrace: stack,
      );
      emit(
        PartnerAvailabilityState(
          status: PartnerAvailabilityStatus.unavailable,
          orderId: orderId,
          message: 'Could not reach partner room',
        ),
      );
    }
  }

  Future<void> refresh() async {
    _started = false;
    await _locationSub?.cancel();
    await _eventSub?.cancel();
    await _statusSub?.cancel();
    _locationSub = null;
    _eventSub = null;
    _statusSub = null;
    await start();
  }

  /// Builds a trackable active ride for the shared backend order.
  Future<ActiveRide> buildAcceptRide({
    PlaceLocation? pickup,
    PlaceLocation? destination,
  }) async {
    final String orderId = state.orderId ?? EnvConfig.backendOrderId;
    AppLogger.i('Partner', 'Accept ride tapped — building ActiveRide orderId=$orderId');
    RouteInfo? route;
    try {
      route = await _generateRoute.fetchRouteOnce(orderId: orderId);
    } catch (error) {
      AppLogger.e('Partner', 'generate-route during accept failed', error);
      route = null;
    }

    final List<LatLng> points = route?.polylinePoints ?? const [];
    final PlaceLocation from = pickup ??
        (points.isNotEmpty
            ? PlaceLocation(
                id: 'live_pickup',
                name: 'Partner pickup',
                address: 'Live order pickup',
                coordinates: points.first,
              )
            : HyderabadMockData.kukatpally);
    final PlaceLocation to = destination ??
        (points.length >= 2
            ? PlaceLocation(
                id: 'live_drop',
                name: 'Partner drop',
                address: 'Live order destination',
                coordinates: points.last,
              )
            : HyderabadMockData.hitechCity);

    final VehicleCategory vehicle = HyderabadMockData.categories.first;
    final int distance = route?.distanceMeters ?? 2200;
    final int duration = route?.durationSeconds ?? 270;
    final LatLng partnerPoint =
        state.lastPartnerCoordinates ?? from.coordinates;

    return ActiveRide(
      id: orderId,
      pickup: from,
      destination: to,
      stops: const [],
      routePoints: points.length >= 2
          ? points
          : [from.coordinates, to.coordinates],
      vehicle: vehicle,
      fare: FareEstimate(
        vehicle: vehicle,
        breakdown: const FareBreakdown(
          baseFareInr: 29,
          distanceChargeInr: 40,
          timeChargeInr: 10,
          bookingFeeInr: 5,
          discountInr: 0,
          taxesInr: 5,
          totalInr: 89,
        ),
        distanceMeters: distance,
        durationSeconds: duration,
        etaMinutes: (duration / 60).round().clamp(1, 99),
        isDemoPricing: false,
      ),
      paymentMethod: PaymentMethod.cash,
      status: RideLifecycleStatus.driverAssigned,
      driver: AssignedDriver(
        id: 'partner_live',
        name: 'Live Partner',
        rating: 4.9,
        tripsCompleted: 0,
        vehicleModel: 'Partner vehicle',
        registrationNumber: 'LIVE',
        vehicleType: vehicle.type,
        etaMinutes: 4,
        phoneMasked: '98XXXX0000',
        photoInitials: 'LP',
        rideOtp: '0000',
        coordinates: partnerPoint,
      ),
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<void> close() async {
    await _locationSub?.cancel();
    await _eventSub?.cancel();
    await _statusSub?.cancel();
    return super.close();
  }
}
