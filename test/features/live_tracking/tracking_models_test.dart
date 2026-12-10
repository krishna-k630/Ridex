import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/features/live_tracking/domain/tracking_models.dart';

void main() {
  test('snapshot reads places and latestLocation', () {
    final TrackingOrder order = TrackingOrder.fromSnapshot({
      'orderId': '846287r2tugjw32u4527425462424',
      'customerId': 'CUST_1',
      'deliveryPartnerId': 'DP_101',
      'status': 'TRACKING_ACTIVE',
      'source': {
        'name': 'Spice Kitchen',
        'lat': 17.49809767545057,
        'lng': 78.38031959985292,
      },
      'destination': {
        'address': 'Hitech City',
        'lat': 17.498761195307345,
        'lng': 78.38881614789744,
      },
      'latestLocation': {
        'latitude': 17.4981,
        'longitude': 78.3803,
        'accuracy': 10,
        'heading': 180,
        'speed': 8.5,
        'timestamp': 1796710000000,
        'receivedAt': '2026-12-09T04:43:00.000Z',
      },
    });

    expect(order.source?.label, 'Spice Kitchen');
    expect(order.destination?.label, 'Hitech City');
    expect(order.latestLocation?.latitude, 17.4981);
    expect(order.latestLocation?.speedKmh, closeTo(30.6, 0.01));
    expect(order.latestLocation?.speedLabel, '30.6 km/h');
  });

  test('location:update envelope uses nested latestLocation', () {
    final LocationUpdateEnvelope update = LocationUpdateEnvelope.fromDynamic({
      'orderId': '846287r2tugjw32u4527425462424',
      'status': 'TRACKING_ACTIVE',
      'latestLocation': {
        'latitude': 17.498051,
        'longitude': 78.3803256,
        'accuracy': 10.024999618530273,
        'heading': 89.96112823486328,
        'speed': 0.1086474135518074,
        'timestamp': 1796798228896,
        'receivedAt': '2026-12-09T06:37:08.833Z',
      },
    });

    expect(update.orderId, '846287r2tugjw32u4527425462424');
    expect(update.status, 'TRACKING_ACTIVE');
    expect(update.latestLocation.latitude, 17.498051);
    expect(update.latestLocation.longitude, 78.3803256);
    expect(update.latestLocation.heading, closeTo(89.96, 0.01));
  });

  test('route labels convert meters and duration seconds', () {
    final RoadRoute route = RoadRoute.fromResponse({
      'route': {
        'distanceMeters': 2185,
        'duration': '251s',
        'encodedPolyline': 'arxiButk}MDo@RJPJFBFBD?D@H@AM',
      },
    });

    expect(route.distanceLabel, '2.19 km');
    expect(route.etaLabel, '5 min');
    expect(route.points.length, greaterThan(1));
  });
}
