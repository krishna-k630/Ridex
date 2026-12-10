import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/features/active_ride/data/services/demo_tracking_simulator.dart';
import 'package:ridex_customer/services/realtime/mock_realtime_service.dart';
import 'package:ridex_customer/services/realtime/realtime_events.dart';
import 'package:ridex_customer/shared/models/lat_lng.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('emits location updates along path then arrived', () async {
    final MockRealtimeService realtime = MockRealtimeService();
    final DemoTrackingSimulator sim = DemoTrackingSimulator(realtime);
    final List<DriverLocationUpdate> locations = [];
    final List<String> events = [];

    final subLoc = realtime.driverLocations.listen(locations.add);
    final subEvt = realtime.rideEvents.listen((e) => events.add(e.name));

    await realtime.connect(authToken: 'demo');
    sim.startApproaching(
      rideId: 'r1',
      pathToPickup: const [
        LatLng(12.97, 77.59),
        LatLng(12.971, 77.591),
        LatLng(12.972, 77.592),
      ],
    );

    await Future<void>.delayed(const Duration(milliseconds: 3200));

    expect(locations, isNotEmpty);
    expect(events, contains(RealtimeEventNames.rideArriving));
    expect(events, contains(RealtimeEventNames.rideArrived));

    sim.dispose();
    await subLoc.cancel();
    await subEvt.cancel();
    await realtime.dispose();
  });
}
