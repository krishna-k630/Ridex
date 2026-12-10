import '../../../../shared/models/lat_lng.dart';
import '../entities/route_info.dart';

abstract class RouteRepository {
  Future<RouteInfo> getDrivingRoute({
    required LatLng origin,
    required LatLng destination,
    List<LatLng> waypoints = const [],
  });
}
