part of 'route_bloc.dart';

enum RouteStatus { initial, loading, ready, failure }

class RouteState extends Equatable {
  const RouteState({
    this.status = RouteStatus.initial,
    this.route,
    this.message,
  });

  final RouteStatus status;
  final RouteInfo? route;
  final String? message;

  RouteState copyWith({
    RouteStatus? status,
    RouteInfo? route,
    String? message,
    bool clearRoute = false,
    bool clearMessage = false,
  }) {
    return RouteState(
      status: status ?? this.status,
      route: clearRoute ? null : (route ?? this.route),
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [status, route, message];
}
