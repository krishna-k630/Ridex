import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../shared/map_motion/location_sample.dart';
import '../../../../shared/map_motion/location_stream_manager.dart';
import '../../../../shared/map_motion/map_animation_config.dart';
import '../../../../shared/map_motion/tracking_session_manager.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../data/order_tracking_socket.dart';
import '../../data/tracking_route_api.dart';
import '../../domain/tracking_models.dart';

sealed class OrderTrackingEvent extends Equatable {
  const OrderTrackingEvent();

  @override
  List<Object?> get props => const [];
}

class OrderTrackingStarted extends OrderTrackingEvent {
  const OrderTrackingStarted({required this.baseUrl, required this.orderId});

  final String baseUrl;
  final String orderId;

  @override
  List<Object?> get props => [baseUrl, orderId];
}

class _SnapshotArrived extends OrderTrackingEvent {
  const _SnapshotArrived(this.order);

  final TrackingOrder order;

  @override
  List<Object?> get props => [order];
}

class _LocationArrived extends OrderTrackingEvent {
  const _LocationArrived(this.update);

  final LocationUpdateEnvelope update;

  @override
  List<Object?> get props => [update];
}

class _DestinationArrived extends OrderTrackingEvent {
  const _DestinationArrived(this.destination);

  final TrackingPlace destination;

  @override
  List<Object?> get props => [destination];
}

class _SocketFailed extends OrderTrackingEvent {
  const _SocketFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class _SocketConnected extends OrderTrackingEvent {
  const _SocketConnected();
}

class TrackingRefreshRequested extends OrderTrackingEvent {
  const TrackingRefreshRequested();
}

/// The map detected a real route deviation at [from].
class TrackingRerouteRequested extends OrderTrackingEvent {
  const TrackingRerouteRequested(this.from);

  final LatLng from;

  @override
  List<Object?> get props => [from];
}

class _SocketReconnecting extends OrderTrackingEvent {
  const _SocketReconnecting();
}

class _StalenessTicked extends OrderTrackingEvent {
  const _StalenessTicked();
}

enum TrackingLinkStatus {
  connecting,
  live,
  reconnecting,
  stale,
  offline,
  error,
}

class OrderTrackingState extends Equatable {
  const OrderTrackingState({
    this.link = TrackingLinkStatus.connecting,
    this.orderId = '',
    this.customerId,
    this.deliveryPartnerId,
    this.status,
    this.source,
    this.destination,
    this.partner,
    this.sample,
    this.route,
    this.errorMessage,
    this.lastLocationAt,
    this.speedLabel = '—',
    this.refreshingRoute = false,
  });

  final TrackingLinkStatus link;
  final String orderId;
  final String? customerId;
  final String? deliveryPartnerId;
  final String? status;
  final TrackingPlace? source;
  final TrackingPlace? destination;
  final PartnerLocation? partner;

  /// Latest accepted captain fix, for the map.
  final LocationSample? sample;
  final RoadRoute? route;
  final String? errorMessage;
  final DateTime? lastLocationAt;
  final String speedLabel;
  final bool refreshingRoute;

  bool get isLive => link == TrackingLinkStatus.live;

  TrackingStage get stage => trackingStageForOrderStatus(status);

  String get pillLabel {
    if (link == TrackingLinkStatus.offline) {
      return 'Offline · Last seen ${formatClock(lastLocationAt)}';
    }
    if (link == TrackingLinkStatus.reconnecting) return 'Reconnecting…';
    if (link == TrackingLinkStatus.stale) {
      return 'Location delayed · ${formatClock(lastLocationAt)}';
    }
    if (link == TrackingLinkStatus.live) return 'LIVE';
    if (link == TrackingLinkStatus.error) return 'Error';
    return status ?? 'Connecting';
  }

  OrderTrackingState copyWith({
    TrackingLinkStatus? link,
    String? orderId,
    String? customerId,
    String? deliveryPartnerId,
    String? status,
    TrackingPlace? source,
    TrackingPlace? destination,
    PartnerLocation? partner,
    LocationSample? sample,
    RoadRoute? route,
    String? errorMessage,
    DateTime? lastLocationAt,
    String? speedLabel,
    bool? refreshingRoute,
    bool clearError = false,
  }) {
    return OrderTrackingState(
      link: link ?? this.link,
      orderId: orderId ?? this.orderId,
      customerId: customerId ?? this.customerId,
      deliveryPartnerId: deliveryPartnerId ?? this.deliveryPartnerId,
      status: status ?? this.status,
      source: source ?? this.source,
      destination: destination ?? this.destination,
      partner: partner ?? this.partner,
      sample: sample ?? this.sample,
      route: route ?? this.route,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastLocationAt: lastLocationAt ?? this.lastLocationAt,
      speedLabel: speedLabel ?? this.speedLabel,
      refreshingRoute: refreshingRoute ?? this.refreshingRoute,
    );
  }

  @override
  List<Object?> get props => [
    link,
    orderId,
    customerId,
    deliveryPartnerId,
    status,
    source,
    destination,
    partner,
    sample,
    route,
    errorMessage,
    lastLocationAt,
    speedLabel,
    refreshingRoute,
  ];
}

String formatClock(DateTime? time) {
  if (time == null) return '—';
  final DateTime local = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
}

class OrderTrackingBloc extends Bloc<OrderTrackingEvent, OrderTrackingState> {
  OrderTrackingBloc({
    required ApiClient apiClient,
    OrderTrackingSocket? socket,
    TrackingRouteApi? routeApi,
  }) : _socket = socket ?? OrderTrackingSocket(),
       _routeApi = routeApi ?? TrackingRouteApi(apiClient),
       super(const OrderTrackingState()) {
    on<OrderTrackingStarted>(_onStarted);
    on<_SnapshotArrived>(_onSnapshot);
    on<_LocationArrived>(_onLocation);
    on<_DestinationArrived>(_onDestination);
    on<_SocketFailed>(_onSocketFailed);
    on<_SocketConnected>(_onConnected);
    on<TrackingRefreshRequested>(_onRefresh);
    on<_StalenessTicked>(_onStale);
    on<TrackingRerouteRequested>(_onReroute);
    on<_SocketReconnecting>(_onReconnecting);
  }

  final OrderTrackingSocket _socket;
  final TrackingRouteApi _routeApi;
  final LocationStreamManager _gate = LocationStreamManager();
  Timer? _staleTimer;
  DateTime? _lastRouteFetchAt;
  bool _routeInFlight = false;
  String _baseUrl = '';
  TrackingStage? _routeStage;

  /// Reroutes are never faster than this (Routes API cost).
  static const Duration routeThrottle = MapAnimationConfig.minRerouteInterval;
  static const Duration offlineAfter = Duration(seconds: 45);

  Future<void> _onStarted(
    OrderTrackingStarted event,
    Emitter<OrderTrackingState> emit,
  ) async {
    _baseUrl = event.baseUrl;
    _gate.reset(rideId: event.orderId);
    _routeStage = null;
    emit(
      state.copyWith(
        orderId: event.orderId,
        link: TrackingLinkStatus.connecting,
        clearError: true,
      ),
    );
    _staleTimer?.cancel();
    _staleTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!isClosed) add(const _StalenessTicked());
    });
    _socket.connect(
      baseUrl: event.baseUrl,
      orderId: event.orderId,
      onConnected: () {
        if (!isClosed) add(const _SocketConnected());
      },
      onSnapshot: (order) {
        if (!isClosed) add(_SnapshotArrived(order));
      },
      onLocation: (update) {
        if (!isClosed) add(_LocationArrived(update));
      },
      onDestination: (destination) {
        if (!isClosed) add(_DestinationArrived(destination));
      },
      onError: (message) {
        if (!isClosed) add(_SocketFailed(message));
      },
      onReconnecting: () {
        if (!isClosed) add(const _SocketReconnecting());
      },
    );
  }

  void _onReconnecting(
    _SocketReconnecting event,
    Emitter<OrderTrackingState> emit,
  ) {
    // Keep the last valid location on the map; never animate during the gap.
    emit(state.copyWith(link: TrackingLinkStatus.reconnecting));
  }

  void _onConnected(_SocketConnected event, Emitter<OrderTrackingState> emit) {
    if (state.link == TrackingLinkStatus.error ||
        state.link == TrackingLinkStatus.connecting ||
        state.link == TrackingLinkStatus.reconnecting) {
      emit(
        state.copyWith(
          link: state.lastLocationAt == null
              ? TrackingLinkStatus.connecting
              : TrackingLinkStatus.live,
        ),
      );
    }
  }

  Future<void> _onSnapshot(
    _SnapshotArrived event,
    Emitter<OrderTrackingState> emit,
  ) async {
    final TrackingOrder order = event.order;
    if (order.deliveryPartnerId != null &&
        order.deliveryPartnerId!.trim().isNotEmpty) {
      _gate.expectedCaptainId = order.deliveryPartnerId;
    }
    // A snapshot arrives on every (re)join. Its latestLocation restores the
    // newest valid position after a reconnect; an older one is ignored.
    final PartnerLocation? latest = order.latestLocation;
    LocationSample? accepted;
    if (latest != null) {
      final LocationSample sample = latest.toSample(
        arrivedAt: DateTime.now(),
        orderId: order.orderId.isEmpty ? null : order.orderId,
      );
      if (_gate.offer(sample) == null) accepted = sample;
    }
    emit(
      state.copyWith(
        orderId: order.orderId.isEmpty ? state.orderId : order.orderId,
        customerId: order.customerId,
        deliveryPartnerId: order.deliveryPartnerId,
        status: order.status,
        source: order.source,
        destination: order.destination,
        partner: accepted == null ? state.partner : latest,
        sample: accepted,
        lastLocationAt: accepted?.receivedAt,
        speedLabel: accepted == null ? state.speedLabel : latest!.speedLabel,
        clearError: true,
      ),
    );
    await _fetchRouteIfNeeded(emit);
  }

  Future<void> _onLocation(
    _LocationArrived event,
    Emitter<OrderTrackingState> emit,
  ) async {
    final PartnerLocation location = event.update.latestLocation;
    final DateTime arrivedAt = DateTime.now();
    final LocationSample sample = location.toSample(
      arrivedAt: arrivedAt,
      orderId: event.update.orderId.isEmpty ? null : event.update.orderId,
    );
    final LocationSample withCaptain = event.update.captainId == null
        ? sample
        : LocationSample(
            position: sample.position,
            timestamp: sample.timestamp,
            receivedAt: sample.receivedAt,
            rideId: sample.rideId,
            captainId: event.update.captainId,
            headingDegrees: sample.headingDegrees,
            speedMps: sample.speedMps,
            accuracyMeters: sample.accuracyMeters,
            sequence: sample.sequence,
          );
    final String? newStatus = event.update.status;
    if (_gate.offer(withCaptain) != null) {
      // Rejected (other ride/captain, duplicate, late, inaccurate, jump).
      if (newStatus != null && newStatus != state.status) {
        emit(state.copyWith(status: newStatus));
        await _fetchRouteIfNeeded(emit);
      }
      return;
    }
    emit(
      state.copyWith(
        status: newStatus ?? state.status,
        partner: location,
        sample: withCaptain,
        speedLabel: location.speedLabel,
        lastLocationAt: arrivedAt,
        link: TrackingLinkStatus.live,
        clearError: true,
      ),
    );
    // No route refresh per GPS fix. Only a stage change or a detected
    // deviation fetches a new route.
    await _fetchRouteIfNeeded(emit);
  }

  Future<void> _fetchRouteIfNeeded(Emitter<OrderTrackingState> emit) async {
    final TrackingStage stage = state.stage;
    if (stage.ended) return;
    if (state.route != null && _routeStage == stage) return;
    final bool fetched = await _fetchRoute(emit, force: true);
    if (fetched) _routeStage = stage;
  }

  Future<void> _onReroute(
    TrackingRerouteRequested event,
    Emitter<OrderTrackingState> emit,
  ) {
    return _fetchRoute(emit, force: false, origin: event.from);
  }

  Future<void> _onDestination(
    _DestinationArrived event,
    Emitter<OrderTrackingState> emit,
  ) async {
    emit(state.copyWith(destination: event.destination, clearError: true));
    _routeStage = null;
    await _fetchRouteIfNeeded(emit);
  }

  void _onSocketFailed(_SocketFailed event, Emitter<OrderTrackingState> emit) {
    emit(
      state.copyWith(
        link: TrackingLinkStatus.error,
        errorMessage: event.message,
      ),
    );
  }

  Future<void> _onRefresh(
    TrackingRefreshRequested event,
    Emitter<OrderTrackingState> emit,
  ) async {
    await _fetchRoute(emit, force: true);
  }

  void _onStale(_StalenessTicked event, Emitter<OrderTrackingState> emit) {
    final DateTime? seen = state.lastLocationAt;
    if (seen == null) return;
    if (state.link == TrackingLinkStatus.reconnecting ||
        state.link == TrackingLinkStatus.error) {
      return;
    }
    final Duration age = DateTime.now().difference(seen);
    final TrackingLinkStatus next = age > offlineAfter
        ? TrackingLinkStatus.offline
        : (age > MapAnimationConfig.staleAfter
              ? TrackingLinkStatus.stale
              : TrackingLinkStatus.live);
    if (next != state.link) emit(state.copyWith(link: next));
  }

  /// Returns true when a route was fetched. The current route stays on the
  /// map while a replacement is loading or if the fetch fails.
  Future<bool> _fetchRoute(
    Emitter<OrderTrackingState> emit, {
    required bool force,
    LatLng? origin,
  }) async {
    final DateTime? last = _lastRouteFetchAt;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < routeThrottle) {
      AppLogger.i('Track', 'route refresh throttled');
      return false;
    }
    final LatLng? from =
        origin ??
        state.sample?.position ??
        state.partner?.coordinates ??
        state.source?.coordinates;
    if (from == null || state.orderId.isEmpty) return false;
    if (_routeInFlight) return false;
    _routeInFlight = true;
    _lastRouteFetchAt = DateTime.now();
    emit(state.copyWith(refreshingRoute: true));
    try {
      AppLogger.i(
        'Track',
        'POST /generate-route orderId=${state.orderId} '
            'origin=${from.latitude},${from.longitude} base=$_baseUrl',
      );
      final RoadRoute route = await _routeApi.generate(
        orderId: state.orderId,
        lat: from.latitude,
        lng: from.longitude,
      );
      emit(
        state.copyWith(route: route, refreshingRoute: false, clearError: true),
      );
      return true;
    } catch (error) {
      AppLogger.e('Track', 'generate-route failed', error);
      emit(
        state.copyWith(
          refreshingRoute: false,
          errorMessage: 'Route refresh failed',
        ),
      );
      return false;
    } finally {
      _routeInFlight = false;
    }
  }

  @override
  Future<void> close() {
    _staleTimer?.cancel();
    _socket.disconnect();
    return super.close();
  }
}
