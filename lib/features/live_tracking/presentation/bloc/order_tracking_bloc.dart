import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/utils/app_logger.dart';
import '../../data/order_tracking_socket.dart';
import '../../data/tracking_route_api.dart';
import '../../domain/tracking_models.dart';

sealed class OrderTrackingEvent extends Equatable {
  const OrderTrackingEvent();

  @override
  List<Object?> get props => const [];
}

class OrderTrackingStarted extends OrderTrackingEvent {
  const OrderTrackingStarted({
    required this.baseUrl,
    required this.orderId,
  });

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

class _StalenessTicked extends OrderTrackingEvent {
  const _StalenessTicked();
}

enum TrackingLinkStatus { connecting, live, offline, error }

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
  final RoadRoute? route;
  final String? errorMessage;
  final DateTime? lastLocationAt;
  final String speedLabel;
  final bool refreshingRoute;

  bool get isLive => link == TrackingLinkStatus.live;

  String get pillLabel {
    if (link == TrackingLinkStatus.offline) {
      return 'Offline · Last seen ${formatClock(lastLocationAt)}';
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
  })  : _socket = socket ?? OrderTrackingSocket(),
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
  }

  final OrderTrackingSocket _socket;
  final TrackingRouteApi _routeApi;
  Timer? _staleTimer;
  DateTime? _lastRouteFetchAt;
  bool _routeInFlight = false;
  String _baseUrl = '';

  static const Duration routeThrottle = Duration(seconds: 25);
  static const Duration offlineAfter = Duration(seconds: 20);

  Future<void> _onStarted(
    OrderTrackingStarted event,
    Emitter<OrderTrackingState> emit,
  ) async {
    _baseUrl = event.baseUrl;
    emit(
      state.copyWith(
        orderId: event.orderId,
        link: TrackingLinkStatus.connecting,
        clearError: true,
      ),
    );
    _staleTimer?.cancel();
    _staleTimer = Timer.periodic(const Duration(seconds: 5), (_) {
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
    );
  }

  void _onConnected(_SocketConnected event, Emitter<OrderTrackingState> emit) {
    if (state.link == TrackingLinkStatus.error ||
        state.link == TrackingLinkStatus.connecting) {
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
    final PartnerLocation? latest = order.latestLocation;
    emit(
      state.copyWith(
        orderId: order.orderId.isEmpty ? state.orderId : order.orderId,
        customerId: order.customerId,
        deliveryPartnerId: order.deliveryPartnerId,
        status: order.status,
        source: order.source,
        destination: order.destination,
        partner: latest ?? state.partner,
        speedLabel: latest?.speedLabel ?? state.speedLabel,
        link: state.link == TrackingLinkStatus.error
            ? TrackingLinkStatus.error
            : state.link,
        clearError: true,
      ),
    );
    await _fetchRoute(emit, force: true);
  }

  Future<void> _onLocation(
    _LocationArrived event,
    Emitter<OrderTrackingState> emit,
  ) async {
    final PartnerLocation location = event.update.latestLocation;
    emit(
      state.copyWith(
        orderId: event.update.orderId.isEmpty
            ? state.orderId
            : event.update.orderId,
        status: event.update.status ?? state.status,
        partner: location,
        speedLabel: location.speedLabel,
        lastLocationAt: DateTime.now(),
        link: TrackingLinkStatus.live,
        clearError: true,
      ),
    );
    await _fetchRoute(emit, force: false);
  }

  Future<void> _onDestination(
    _DestinationArrived event,
    Emitter<OrderTrackingState> emit,
  ) async {
    emit(state.copyWith(destination: event.destination, clearError: true));
    await _fetchRoute(emit, force: true);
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
  ) {
    return _fetchRoute(emit, force: true);
  }

  void _onStale(_StalenessTicked event, Emitter<OrderTrackingState> emit) {
    final DateTime? seen = state.lastLocationAt;
    if (seen == null) return;
    final bool offline = DateTime.now().difference(seen) > offlineAfter;
    if (offline && state.link != TrackingLinkStatus.offline) {
      emit(state.copyWith(link: TrackingLinkStatus.offline));
    } else if (!offline &&
        state.link == TrackingLinkStatus.offline &&
        state.partner != null) {
      emit(state.copyWith(link: TrackingLinkStatus.live));
    }
  }

  Future<void> _fetchRoute(
    Emitter<OrderTrackingState> emit, {
    required bool force,
  }) async {
    final DateTime? last = _lastRouteFetchAt;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < routeThrottle) {
      AppLogger.i('Track', 'route refresh throttled');
      return;
    }
    final origin = state.partner?.coordinates ?? state.source?.coordinates;
    if (origin == null || state.orderId.isEmpty) return;
    if (_routeInFlight) return;
    _routeInFlight = true;
    _lastRouteFetchAt = DateTime.now();
    emit(state.copyWith(refreshingRoute: true));
    try {
      AppLogger.i(
        'Track',
        'POST /generate-route orderId=${state.orderId} '
        'origin=${origin.latitude},${origin.longitude} base=$_baseUrl',
      );
      final RoadRoute route = await _routeApi.generate(
        orderId: state.orderId,
        lat: origin.latitude,
        lng: origin.longitude,
      );
      emit(
        state.copyWith(
          route: route,
          refreshingRoute: false,
          clearError: true,
        ),
      );
    } catch (error) {
      AppLogger.e('Track', 'generate-route failed', error);
      emit(
        state.copyWith(
          refreshingRoute: false,
          errorMessage: 'Route refresh failed',
        ),
      );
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
