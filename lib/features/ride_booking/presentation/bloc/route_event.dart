part of 'route_bloc.dart';

sealed class RouteEvent extends Equatable {
  const RouteEvent();

  @override
  List<Object?> get props => [];
}

class RouteRequested extends RouteEvent {
  const RouteRequested({
    required this.origin,
    required this.destination,
    this.waypoints = const [],
  });

  final LatLng origin;
  final LatLng destination;
  final List<LatLng> waypoints;

  @override
  List<Object?> get props => [origin, destination, waypoints];
}

class RouteCleared extends RouteEvent {
  const RouteCleared();
}
