import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/services/realtime/location_update_parser.dart';

void main() {
  test('parses flat partner location with epoch-ms timestamp', () {
    final ParsedPartnerLocation? parsed = parsePartnerLocation({
      'latitude': 17.498051,
      'longitude': 78.3803256,
      'accuracy': 10.024999618530273,
      'heading': 89.96112823486328,
      'speed': 0.1086474135518074,
      'timestamp': 1796798228896,
      'receivedAt': '2026-12-09T06:37:08.833Z',
    });

    expect(parsed, isNotNull);
    expect(parsed!.coordinates.latitude, 17.498051);
    expect(parsed.coordinates.longitude, 78.3803256);
    expect(parsed.headingDegrees, closeTo(89.96112823486328, 0.0001));
    expect(parsed.speedMps, closeTo(0.1086474135518074, 0.0001));
    expect(parsed.accuracyMeters, closeTo(10.024999618530273, 0.0001));
    expect(parsed.orderId, isNull);
    expect(
      parsed.timestamp.toUtc(),
      DateTime.fromMillisecondsSinceEpoch(1796798228896, isUtc: true),
    );
  });

  test('reads latitude from nested latestLocation', () {
    final ParsedPartnerLocation? parsed = parsePartnerLocation({
      'orderId': '846287r2tugjw32u4527425462424',
      'status': 'TRACKING_ACTIVE',
      'latestLocation': {
        'latitude': 17.498051,
        'longitude': 78.3803256,
        'accuracy': 10.02,
        'heading': 89.96,
        'speed': 0.11,
        'timestamp': 1796798228896,
        'receivedAt': '2026-12-09T06:37:08.833Z',
      },
    });
    expect(parsed, isNotNull);
    expect(parsed!.coordinates.latitude, 17.498051);
    expect(parsed.coordinates.longitude, 78.3803256);
    expect(parsed.orderId, '846287r2tugjw32u4527425462424');
    expect(parsed.headingDegrees, closeTo(89.96, 0.001));
  });

  test('uses receivedAt when timestamp is missing', () {
    final ParsedPartnerLocation? parsed = parsePartnerLocation({
      'lat': 17.5,
      'lng': 78.38,
      'receivedAt': '2026-12-09T06:37:08.833Z',
    });
    expect(parsed, isNotNull);
    expect(parsed!.timestamp.toUtc().toIso8601String(),
        '2026-12-09T06:37:08.833Z');
  });
}
