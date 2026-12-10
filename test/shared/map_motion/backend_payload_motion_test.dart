import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/services/realtime/location_update_parser.dart';
import 'package:ridex_customer/shared/map_motion/geo_math.dart';
import 'package:ridex_customer/shared/map_motion/location_sample.dart';
import 'package:ridex_customer/shared/map_motion/location_stream_manager.dart';
import 'package:ridex_customer/shared/map_motion/route_progress_controller.dart';
import 'package:ridex_customer/shared/map_motion/vehicle_motion_controller.dart';
import 'package:ridex_customer/shared/models/lat_lng.dart';

/// The exact payload shape the backend sends (`location:update`), one fix
/// every 10 s, speed field near zero.
Map<String, dynamic> payload(double lat, double lng, int timestampMs) =>
    <String, dynamic>{
      'latitude': lat,
      'longitude': lng,
      'accuracy': 10.024999618530273,
      'heading': 89.96112823486328,
      'speed': 0.1086474135518074,
      'timestamp': timestampMs,
      'receivedAt': DateTime.fromMillisecondsSinceEpoch(
        timestampMs - 63,
        isUtc: true,
      ).toIso8601String(),
    };

LocationSample toSample(ParsedPartnerLocation p, DateTime arrived) =>
    LocationSample(
      position: p.coordinates,
      timestamp: p.timestamp,
      receivedAt: arrived,
      headingDegrees: p.hasHeading ? p.headingDegrees : null,
      speedMps: p.hasSpeed ? p.speedMps : null,
      accuracyMeters: p.accuracyMeters,
      sequence: p.sequence,
    );

void main() {
  test('backend payload parses as-is', () {
    final ParsedPartnerLocation? p = parsePartnerLocation(
      payload(17.498051, 78.3803256, 1796798228896),
    );
    expect(p, isNotNull);
    expect(p!.coordinates, const LatLng(17.498051, 78.3803256));
    expect(p.accuracyMeters, closeTo(10.02, 0.01));
    expect(p.speedMps, closeTo(0.109, 0.001));
    expect(p.timestamp.millisecondsSinceEpoch, 1796798228896);
  });

  test('walking east with these payloads: bike moves on every frame, '
      'no stops, no jumps', () {
    final LocationStreamManager gate = LocationStreamManager();
    final VehicleMotionController motion = VehicleMotionController(
      RouteProgressController(),
    );
    const int startMs = 1796798228896;
    final DateTime phone0 = DateTime.utc(2026, 12, 10, 7);
    // ~1.2 m/s east: 12 m between fixes, 10 s apart.
    const double stepLng = 0.000113;
    LatLng? lastRendered;
    double maxFrameJump = 0;
    int stalledFrames = 0;
    for (int i = 0; i < 6; i++) {
      final DateTime arrived = phone0.add(Duration(seconds: i * 10));
      final ParsedPartnerLocation p = parsePartnerLocation(
        payload(17.498051, 78.3803256 + i * stepLng, startMs + i * 10000),
      )!;
      final LocationSample s = toSample(p, arrived);
      expect(gate.offer(s), isNull, reason: 'fix $i rejected');
      motion.ingest(s, arrived);
      for (int ms = 16; ms < 10000; ms += 16) {
        motion.tick(arrived.add(Duration(milliseconds: ms)));
        final LatLng now = motion.pose!.position;
        final LatLng? prev = lastRendered;
        if (prev != null) {
          final double d = GeoMath.meters(prev, now);
          if (d > maxFrameJump) maxFrameJump = d;
          if (i >= 2 && d < 1e-4) stalledFrames += 1;
        }
        lastRendered = now;
      }
    }
    // Once the 10 s rhythm is measured the bike never stops between fixes,
    // and no single frame moves it more than a few centimetres.
    expect(stalledFrames, 0);
    expect(maxFrameJump, lessThan(0.5));
  });

  test('standing still with these payloads: bike does not wander', () {
    final VehicleMotionController motion = VehicleMotionController(
      RouteProgressController(),
    );
    final DateTime phone0 = DateTime.utc(2026, 12, 10, 7);
    const List<double> jitter = <double>[0, 0.00002, -0.00001, 0.00001];
    for (int i = 0; i < jitter.length; i++) {
      final DateTime arrived = phone0.add(Duration(seconds: i * 10));
      final ParsedPartnerLocation p = parsePartnerLocation(
        payload(17.498051 + jitter[i], 78.3803256, 1796798228896 + i * 10000),
      )!;
      motion.ingest(toSample(p, arrived), arrived);
      motion.tick(arrived.add(const Duration(seconds: 9)));
    }
    expect(
      GeoMath.meters(
        motion.pose!.position,
        const LatLng(17.498051, 78.3803256),
      ),
      lessThan(0.5),
    );
  });

  test('publisher holds a position then jumps 70 m: bike rides there, '
      'no snap', () {
    final VehicleMotionController motion = VehicleMotionController(
      RouteProgressController(),
    );
    final DateTime phone0 = DateTime.utc(2026, 12, 10, 7);
    // Same position every 2 s for 20 s, then 70 m south in one fix.
    for (int i = 0; i <= 10; i++) {
      final DateTime t = phone0.add(Duration(seconds: i * 2));
      motion.ingest(
        toSample(
          parsePartnerLocation(
            payload(17.49796, 78.3801, 1796887175582 + i * 2000),
          )!,
          t,
        ),
        t,
      );
      motion.tick(t.add(const Duration(milliseconds: 1900)));
    }
    final DateTime jumpAt = phone0.add(const Duration(seconds: 22));
    motion.ingest(
      toSample(
        parsePartnerLocation(
          payload(17.49733, 78.3801, 1796887175582 + 22000),
        )!,
        jumpAt,
      ),
      jumpAt,
    );
    expect(motion.currentGlideMs, greaterThanOrEqualTo(4500));
    double maxFrame = 0;
    LatLng prev = motion.pose!.position;
    for (int ms = 16; ms <= 7000; ms += 16) {
      motion.tick(jumpAt.add(Duration(milliseconds: ms)));
      final LatLng now = motion.pose!.position;
      final double d = GeoMath.meters(prev, now);
      if (d > maxFrame) maxFrame = d;
      prev = now;
    }
    // ≤ 15 m/s → at most ~0.25 m per 16 ms frame (ease-in peak a bit more).
    expect(maxFrame, lessThan(0.6));
    expect(
      GeoMath.meters(prev, const LatLng(17.49733, 78.3801)),
      lessThan(0.5),
    );
  });
}
