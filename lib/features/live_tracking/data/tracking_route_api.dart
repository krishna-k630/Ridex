import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/tracking_models.dart';

/// `POST /generate-route` with the partner's current origin.
class TrackingRouteApi {
  TrackingRouteApi(this._apiClient);

  final ApiClient _apiClient;

  Future<RoadRoute> generate({
    required String orderId,
    required double lat,
    required double lng,
  }) async {
    final Response<dynamic> response = await _apiClient.dio.post<dynamic>(
      '/generate-route',
      data: {
        'orderId': orderId,
        'origin': {'lat': lat, 'lng': lng},
      },
    );
    final RoadRoute route = RoadRoute.fromResponse(response.data);
    if (route.points.length < 2) {
      throw const FormatException('Backend polyline could not be decoded');
    }
    return route;
  }
}
