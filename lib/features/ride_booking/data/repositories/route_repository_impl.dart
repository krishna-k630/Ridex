import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../services/location/google_routes_service.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../domain/entities/route_info.dart';
import '../../domain/repositories/route_repository.dart';

class RouteRepositoryImpl implements RouteRepository {
  RouteRepositoryImpl(this._routesService);

  final GoogleRoutesService _routesService;

  @override
  Future<RouteInfo> getDrivingRoute({
    required LatLng origin,
    required LatLng destination,
    List<LatLng> waypoints = const [],
  }) async {
    try {
      return await _routesService.fetchDrivingRoute(
        origin: origin,
        destination: destination,
        waypoints: waypoints,
      );
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    }
  }
}
