import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/core/errors/exceptions.dart';
import 'package:ridex_customer/core/network/api_client.dart';
import 'package:ridex_customer/core/utils/polyline_decoder.dart';
import 'package:ridex_customer/services/location/generate_route_service.dart';
import 'package:ridex_customer/shared/models/lat_lng.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  RequestOptions? lastOptions;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastOptions = options;
    return handler(options);
  }
}

void main() {
  group('PolylineDecoder', () {
    test('decodes a short encoded polyline into points', () {
      // Encoded form of (38.5, -120.2), (40.7, -120.95), (43.252, -126.453)
      const String encoded = '_p~iF~ps|U_ulLnnqC_mqNvxq`@';
      final List<LatLng> points = PolylineDecoder.decode(encoded);
      expect(points.length, greaterThanOrEqualTo(2));
      expect(points.first.latitude, closeTo(38.5, 0.01));
      expect(points.first.longitude, closeTo(-120.2, 0.01));
    });
  });

  group('GenerateRouteService', () {
    late Dio dio;
    late GenerateRouteService service;
    late _RecordingAdapter adapter;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
      adapter = _RecordingAdapter((options) async {
        return ResponseBody.fromString(
          '''
          {
            "route": {
              "encodedPolyline": "_p~iF~ps|U_ulLnnqC_mqNvxq`@",
              "distanceMeters": 4200,
              "duration": "900s"
            }
          }
          ''',
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      dio.httpClientAdapter = adapter;
      service = GenerateRouteService(ApiClient(dio: dio));
    });

    test('POSTs orderId once and maps nested route payload', () async {
      final route = await service.fetchRouteOnce(orderId: 'order_abc');

      expect(adapter.lastOptions?.method, 'POST');
      expect(adapter.lastOptions?.path, '/generate-route');
      expect(adapter.lastOptions?.data, {'orderId': 'order_abc'});
      expect(route.polylinePoints.length, greaterThanOrEqualTo(2));
      expect(route.distanceMeters, 4200);
      expect(route.durationSeconds, 900);
      expect(service.hasFetched('order_abc'), isTrue);
    });

    test('parses flat payload when route wrapper is absent', () async {
      adapter = _RecordingAdapter((options) async {
        return ResponseBody.fromString(
          '''
          {
            "encodedPolyline": "_p~iF~ps|U_ulLnnqC_mqNvxq`@",
            "distanceMeters": 100,
            "duration": 60
          }
          ''',
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      dio.httpClientAdapter = adapter;
      service = GenerateRouteService(ApiClient(dio: dio));

      final route = await service.fetchRouteOnce(orderId: 'flat_1');
      expect(route.durationSeconds, 60);
      expect(route.distanceMeters, 100);
    });

    test('throws when encodedPolyline is empty', () async {
      adapter = _RecordingAdapter((options) async {
        return ResponseBody.fromString(
          '{"route":{"encodedPolyline":"","distanceMeters":1,"duration":"1s"}}',
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      dio.httpClientAdapter = adapter;
      service = GenerateRouteService(ApiClient(dio: dio));

      expect(
        () => service.fetchRouteOnce(orderId: 'bad'),
        throwsA(isA<ServerException>()),
      );
    });
  });
}
