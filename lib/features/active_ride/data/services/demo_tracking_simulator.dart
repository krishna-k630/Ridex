import 'dart:async';
import 'dart:math' as math;

import '../../../../shared/models/lat_lng.dart';
import '../../../../services/realtime/mock_realtime_service.dart';
import '../../../../services/realtime/realtime_events.dart';
import '../../domain/entities/driver_pose.dart';

/// Moves a demo captain along real road polyline points.
/// Clearly demo-only — not live Captain App GPS.
class DemoTrackingSimulator {
  DemoTrackingSimulator(this._realtime);

  final MockRealtimeService _realtime;
  Timer? _timer;
  int _index = 0;
  List<LatLng> _path = const [];
  String? _rideId;
  bool _toPickup = true;

  bool get isRunning => _timer != null;

  void startApproaching({
    required String rideId,
    required List<LatLng> pathToPickup,
  }) {
    _stopTimer();
    _rideId = rideId;
    _path = pathToPickup.length >= 2
        ? pathToPickup
        : (pathToPickup.isEmpty
            ? const [LatLng(0, 0), LatLng(0, 0)]
            : [pathToPickup.first, pathToPickup.first]);
    _index = 0;
    _toPickup = true;
    _realtime.emitRideEvent(
      _realtime.buildEvent(
        name: RealtimeEventNames.rideArriving,
        rideId: rideId,
      ),
    );
    _tick();
    _timer = Timer.periodic(const Duration(milliseconds: 900), (_) => _tick());
  }

  void startTrip({
    required String rideId,
    required List<LatLng> pathToDestination,
  }) {
    _stopTimer();
    _rideId = rideId;
    _path = pathToDestination.length >= 2
        ? pathToDestination
        : pathToDestination;
    _index = 0;
    _toPickup = false;
    _realtime.emitRideEvent(
      _realtime.buildEvent(
        name: RealtimeEventNames.rideStarted,
        rideId: rideId,
      ),
    );
    _tick();
    _timer = Timer.periodic(const Duration(milliseconds: 850), (_) => _tick());
  }

  void stop() => _stopTimer();

  DriverPose? currentPose() {
    if (_path.isEmpty || _rideId == null) return null;
    final int i = _index.clamp(0, _path.length - 1);
    final LatLng here = _path[i];
    final LatLng next = _path[math.min(i + 1, _path.length - 1)];
    final int remaining = _estimateRemainingMeters(i);
    return DriverPose(
      coordinates: here,
      headingDegrees: _bearing(here, next),
      updatedAt: DateTime.now(),
      sequence: i,
      speedMps: 9,
      remainingMeters: remaining,
      etaSeconds: (remaining / 8).round().clamp(30, 3600),
    );
  }

  void _tick() {
    final String? rideId = _rideId;
    if (rideId == null || _path.isEmpty) return;

    if (_index >= _path.length - 1) {
      _stopTimer();
      if (_toPickup) {
        _realtime.emitRideEvent(
          _realtime.buildEvent(
            name: RealtimeEventNames.rideArrived,
            rideId: rideId,
          ),
        );
      } else {
        _realtime.emitRideEvent(
          _realtime.buildEvent(
            name: RealtimeEventNames.rideCompleted,
            rideId: rideId,
            payload: {'reason': 'destination_reached'},
          ),
        );
      }
      return;
    }

    final LatLng here = _path[_index];
    final LatLng next = _path[_index + 1];
    final double heading = _bearing(here, next);
    final int remaining = _estimateRemainingMeters(_index);

    _realtime.emitLocation(
      _realtime.buildLocation(
        rideId: rideId,
        coordinates: here,
        headingDegrees: heading,
      ),
    );

    // Soft status ping near destination.
    if (!_toPickup && remaining < 400 && remaining > 350) {
      _realtime.emitRideEvent(
        _realtime.buildEvent(
          name: RealtimeEventNames.rideStatusUpdate,
          rideId: rideId,
          payload: {'phase': 'destination_approaching'},
        ),
      );
    }

    _index += 1;
  }

  int _estimateRemainingMeters(int index) {
    double meters = 0;
    for (int i = index; i < _path.length - 1; i++) {
      meters += _haversineMeters(_path[i], _path[i + 1]);
    }
    return meters.round();
  }

  double _bearing(LatLng a, LatLng b) {
    final double lat1 = a.latitude * math.pi / 180;
    final double lat2 = b.latitude * math.pi / 180;
    final double dLon = (b.longitude - a.longitude) * math.pi / 180;
    final double y = math.sin(dLon) * math.cos(lat2);
    final double x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  double _haversineMeters(LatLng a, LatLng b) {
    const double r = 6371000;
    final double dLat = (b.latitude - a.latitude) * math.pi / 180;
    final double dLon = (b.longitude - a.longitude) * math.pi / 180;
    final double lat1 = a.latitude * math.pi / 180;
    final double lat2 = b.latitude * math.pi / 180;
    final double h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
    return 2 * r * math.asin(math.sqrt(h));
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() => _stopTimer();
}
