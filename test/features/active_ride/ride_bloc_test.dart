import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/features/active_ride/data/services/demo_tracking_simulator.dart';
import 'package:ridex_customer/features/active_ride/domain/repositories/active_ride_repository.dart';
import 'package:ridex_customer/features/active_ride/presentation/bloc/ride_bloc.dart';
import 'package:ridex_customer/features/home/domain/entities/vehicle_category.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/active_ride.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/assigned_driver.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/cancellation_reason.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/fare_estimate.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/payment_method.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/ride_lifecycle.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/route_info.dart';
import 'package:ridex_customer/core/network/api_client.dart';
import 'package:ridex_customer/services/location/generate_route_service.dart';
import 'package:ridex_customer/services/realtime/mock_realtime_service.dart';
import 'package:ridex_customer/services/realtime/realtime_events.dart';
import 'package:ridex_customer/shared/models/lat_lng.dart';
import 'package:ridex_customer/shared/models/place_location.dart';
import 'package:dio/dio.dart';

class _MemoryRepo implements ActiveRideRepository, ActiveRideActions {
  ActiveRide? stored;

  @override
  List<LatLng> approachPath({
    required LatLng driverStart,
    required LatLng pickup,
    required List<LatLng> tripRoute,
  }) {
    return [driverStart, pickup];
  }

  @override
  Future<void> clear() async => stored = null;

  @override
  Future<void> persist(ActiveRide ride) async => stored = ride;

  @override
  Future<ActiveRide?> restore() async => stored;

  @override
  Future<void> cancelRide({
    required String rideId,
    required CancellationReason reason,
  }) async {}

  @override
  Future<void> confirmOtpVerified({required String rideId}) async {}
}

class _StubGenerateRoute extends GenerateRouteService {
  _StubGenerateRoute({this.route}) : super(ApiClient(dio: Dio()));

  final RouteInfo? route;
  int fetchCount = 0;

  @override
  Future<RouteInfo> fetchRouteOnce({required String orderId}) async {
    fetchCount += 1;
    return route ??
        const RouteInfo(
          polylinePoints: [
            LatLng(12.97, 77.59),
            LatLng(12.98, 77.60),
            LatLng(12.99, 77.61),
          ],
          distanceMeters: 2500,
          durationSeconds: 600,
          summary: 'stub',
        );
  }
}

ActiveRide _sampleRide() {
  const LatLng a = LatLng(12.97, 77.59);
  const LatLng b = LatLng(12.98, 77.60);
  const vehicle = VehicleCategory(
    id: 'bike',
    name: 'Bike',
    description: 'Quick',
    etaMinutes: 3,
    capacity: 1,
    startingFareInr: 29,
    type: VehicleType.bike,
  );
  return ActiveRide(
    id: 'ride_1',
    pickup: const PlaceLocation(
      id: 'p',
      name: 'Pickup',
      address: 'Pickup addr',
      coordinates: a,
    ),
    destination: const PlaceLocation(
      id: 'd',
      name: 'Drop',
      address: 'Drop addr',
      coordinates: b,
    ),
    stops: const [],
    routePoints: const [a, LatLng(12.975, 77.595), b],
    vehicle: vehicle,
    fare: FareEstimate(
      vehicle: vehicle,
      breakdown: const FareBreakdown(
        baseFareInr: 20,
        distanceChargeInr: 10,
        timeChargeInr: 5,
        bookingFeeInr: 2,
        discountInr: 0,
        taxesInr: 2,
        totalInr: 39,
      ),
      distanceMeters: 1200,
      durationSeconds: 400,
      etaMinutes: 7,
    ),
    paymentMethod: PaymentMethod.cash,
    status: RideLifecycleStatus.driverAssigned,
    driver: const AssignedDriver(
      id: 'drv',
      name: 'Demo Captain',
      rating: 4.9,
      tripsCompleted: 120,
      vehicleModel: 'Activa',
      registrationNumber: 'KA01AB1234',
      vehicleType: VehicleType.bike,
      etaMinutes: 4,
      phoneMasked: '98XXXX3210',
      photoInitials: 'DC',
      rideOtp: '4821',
      coordinates: LatLng(12.969, 77.588),
    ),
  );
}

Future<void> _waitFor(
  RideBloc bloc,
  bool Function(RideState s) match, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  if (match(bloc.state)) return;
  await bloc.stream.firstWhere(match).timeout(timeout);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockRealtimeService realtime;
  late DemoTrackingSimulator simulator;
  late _MemoryRepo repo;
  late _StubGenerateRoute generateRoute;
  late RideBloc bloc;

  setUp(() {
    realtime = MockRealtimeService();
    simulator = DemoTrackingSimulator(realtime);
    repo = _MemoryRepo();
    generateRoute = _StubGenerateRoute();
    bloc = RideBloc(
      activeRideRepository: repo,
      rideActions: repo,
      realtime: realtime,
      mockRealtime: realtime,
      simulator: simulator,
      generateRouteService: generateRoute,
      preferBackendRoute: false,
    );
  });

  tearDown(() async {
    await bloc.close();
    simulator.dispose();
    await realtime.dispose();
  });

  test('starts approaching and persists ride', () async {
    bloc.add(RideSessionStarted(_sampleRide()));
    await _waitFor(
      bloc,
      (s) => s.status == RideLifecycleStatus.captainApproaching,
    );
    expect(repo.stored, isNotNull);
    expect(bloc.state.isDemoTracking, isTrue);
    expect(generateRoute.fetchCount, 0);
  });

  test('cancel clears session', () async {
    bloc.add(RideSessionStarted(_sampleRide()));
    await _waitFor(
      bloc,
      (s) => s.status == RideLifecycleStatus.captainApproaching,
    );
    bloc.add(const RideCancelRequested(CancellationReason.changedPlan));
    await _waitFor(
      bloc,
      (s) => s.status == RideLifecycleStatus.rideCancelled,
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(repo.stored, isNull);
  });

  test('otp verify starts trip simulation', () async {
    bloc.add(RideSessionStarted(_sampleRide()));
    await _waitFor(
      bloc,
      (s) => s.status == RideLifecycleStatus.captainApproaching,
    );
    realtime.emitRideEvent(
      realtime.buildEvent(
        name: RealtimeEventNames.rideArrived,
        rideId: 'ride_1',
      ),
    );
    await _waitFor(
      bloc,
      (s) => s.status == RideLifecycleStatus.awaitingOtp,
    );
    bloc.add(const RideSimulateOtpVerified());
    await _waitFor(
      bloc,
      (s) => s.status == RideLifecycleStatus.rideInProgress,
    );
  });

  test('backend route is fetched once and kept stable on location ticks',
      () async {
    const List<LatLng> backendPoints = [
      LatLng(13.00, 77.50),
      LatLng(13.01, 77.51),
      LatLng(13.02, 77.52),
    ];
    generateRoute = _StubGenerateRoute(
      route: const RouteInfo(
        polylinePoints: backendPoints,
        distanceMeters: 3333,
        durationSeconds: 777,
        summary: 'backend',
      ),
    );
    await bloc.close();
    bloc = RideBloc(
      activeRideRepository: repo,
      rideActions: repo,
      realtime: realtime,
      mockRealtime: realtime,
      simulator: simulator,
      generateRouteService: generateRoute,
      preferBackendRoute: true,
    );

    bloc.add(RideSessionStarted(_sampleRide()));
    await _waitFor(
      bloc,
      (s) =>
          s.status == RideLifecycleStatus.captainApproaching &&
          s.usesBackendRoute,
    );

    expect(generateRoute.fetchCount, 1);
    expect(bloc.state.tripRoute, backendPoints);
    expect(bloc.state.routeDistanceMeters, 3333);
    expect(bloc.state.routeDurationSeconds, 777);

    final List<LatLng> before = List<LatLng>.from(bloc.state.tripRoute);
    // The demo simulator shares this bus; stop it so only the "live" fixes
    // below arrive. The fix is far from the last demo fix, so the gate
    // accepts it once a second fix confirms the new location.
    simulator.stop();
    for (int i = 0; i < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      realtime.emitLocation(
        realtime.buildLocation(
          rideId: 'ride_1',
          coordinates: const LatLng(13.005, 77.505),
          headingDegrees: 45,
        ),
      );
    }
    await _waitFor(
      bloc,
      (s) => s.driverPose?.coordinates == const LatLng(13.005, 77.505),
    );

    expect(bloc.state.tripRoute, before);
    expect(generateRoute.fetchCount, 1);
  });

  test('locate partner joins order room and leaves demo tracking on live path',
      () async {
    // Same mock for realtime + mockRealtime → canUseLive is false; still joins.
    bloc.add(RideSessionStarted(_sampleRide()));
    await _waitFor(
      bloc,
      (s) => s.status == RideLifecycleStatus.captainApproaching,
    );

    bloc.add(const RideLocatePartnerRequested());
    await _waitFor(
      bloc,
      (s) =>
          s.message?.toLowerCase().contains('joined local room') == true ||
          s.message?.toLowerCase().contains('waiting for partner') == true,
    );
    expect(bloc.state.backendOrderId, isNotNull);
    // Allow in-flight locate handler to finish before tearDown closes streams.
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });

  test('location update with backend orderId moves marker only', () async {
    bloc.add(RideSessionStarted(_sampleRide()));
    await _waitFor(
      bloc,
      (s) => s.status == RideLifecycleStatus.captainApproaching,
    );

    // Force backend order id into state by recreating with preferBackendRoute.
    await bloc.close();
    generateRoute = _StubGenerateRoute();
    bloc = RideBloc(
      activeRideRepository: repo,
      rideActions: repo,
      realtime: realtime,
      mockRealtime: realtime,
      simulator: simulator,
      generateRouteService: generateRoute,
      preferBackendRoute: true,
    );
    bloc.add(RideSessionStarted(_sampleRide()));
    await _waitFor(bloc, (s) => s.backendOrderId != null);

    final List<LatLng> routeBefore = List<LatLng>.from(bloc.state.tripRoute);
    final String orderId = bloc.state.backendOrderId!;

    // See above: stop the shared demo simulator and confirm the jump.
    simulator.stop();
    for (int i = 0; i < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      realtime.emitLocation(
        realtime.buildLocation(
          rideId: orderId,
          coordinates: const LatLng(12.971, 77.591),
          headingDegrees: 90,
        ),
      );
    }
    await _waitFor(
      bloc,
      (s) => s.driverPose?.coordinates == const LatLng(12.971, 77.591),
    );
    expect(bloc.state.tripRoute, routeBefore);
  });

  test('debug replay drives the bike along the route through the gate',
      () async {
    bloc.add(RideSessionStarted(_sampleRide()));
    await _waitFor(
      bloc,
      (s) => s.status == RideLifecycleStatus.captainApproaching,
    );
    simulator.stop();
    bloc.add(const RideDebugReplayToggled());
    await _waitFor(bloc, (s) => s.debugReplay);
    await _waitFor(
      bloc,
      (s) => s.driverPose?.speedMps == 7,
      timeout: const Duration(seconds: 5),
    );
    final LatLng first = bloc.state.driverPose!.coordinates;
    await _waitFor(
      bloc,
      (s) => s.driverPose != null && s.driverPose!.coordinates != first,
      timeout: const Duration(seconds: 5),
    );
    bloc.add(const RideDebugReplayToggled());
    await _waitFor(bloc, (s) => !s.debugReplay);
  });
}
