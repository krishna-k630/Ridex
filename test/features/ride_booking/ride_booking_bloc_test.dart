import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ridex_customer/features/home/domain/entities/vehicle_category.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/active_ride.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/assigned_driver.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/fare_estimate.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/payment_method.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/ride_booking_args.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/ride_lifecycle.dart';
import 'package:ridex_customer/features/ride_booking/domain/repositories/fare_repository.dart';
import 'package:ridex_customer/features/ride_booking/domain/repositories/ride_repository.dart';
import 'package:ridex_customer/features/ride_booking/domain/services/ride_matching_service.dart';
import 'package:ridex_customer/features/ride_booking/presentation/bloc/ride_booking_bloc.dart';
import 'package:ridex_customer/shared/models/lat_lng.dart';
import 'package:ridex_customer/shared/models/place_location.dart';

class _MockFareRepo extends Mock implements FareRepository {}

class _MockRideRepo extends Mock implements RideRepository {}

const _pickup = PlaceLocation(
  id: 'p1',
  name: 'Pickup',
  address: 'Pickup address',
  coordinates: LatLng(17.44, 78.44),
);

const _drop = PlaceLocation(
  id: 'd1',
  name: 'Drop',
  address: 'Drop address',
  coordinates: LatLng(17.45, 78.38),
);

const _bike = VehicleCategory(
  id: 'bike',
  name: 'Bike',
  description: 'Solo',
  etaMinutes: 3,
  capacity: 1,
  startingFareInr: 29,
  type: VehicleType.bike,
  isRecommended: true,
);

const _fare = FareEstimate(
  vehicle: _bike,
  breakdown: FareBreakdown(
    baseFareInr: 18,
    distanceChargeInr: 32,
    timeChargeInr: 8,
    bookingFeeInr: 5,
    discountInr: 0,
    taxesInr: 3,
    totalInr: 66,
  ),
  distanceMeters: 5000,
  durationSeconds: 600,
  etaMinutes: 3,
);

final _args = RideBookingArgs(
  pickup: _pickup,
  destination: _drop,
  routePoints: const [
    LatLng(17.44, 78.44),
    LatLng(17.445, 78.41),
    LatLng(17.45, 78.38),
  ],
  distanceMeters: 5000,
  durationSeconds: 600,
  preferredCategoryId: 'bike',
);

void main() {
  late _MockFareRepo fareRepo;
  late _MockRideRepo rideRepo;

  setUp(() {
    fareRepo = _MockFareRepo();
    rideRepo = _MockRideRepo();

    when(
      () => fareRepo.estimateFares(
        distanceMeters: any(named: 'distanceMeters'),
        durationSeconds: any(named: 'durationSeconds'),
        couponCode: any(named: 'couponCode'),
      ),
    ).thenAnswer((_) async => const [_fare]);

    when(
      () => rideRepo.createRideRequest(
        pickup: any(named: 'pickup'),
        destination: any(named: 'destination'),
        stops: any(named: 'stops'),
        routePoints: any(named: 'routePoints'),
        vehicle: any(named: 'vehicle'),
        fare: any(named: 'fare'),
        paymentMethod: any(named: 'paymentMethod'),
      ),
    ).thenAnswer(
      (_) async => ActiveRide(
        id: 'ride_1',
        pickup: _pickup,
        destination: _drop,
        stops: const [],
        routePoints: _args.routePoints,
        vehicle: _bike,
        fare: _fare,
        paymentMethod: PaymentMethod.cash,
        status: RideLifecycleStatus.bookingConfirmed,
      ),
    );

    when(() => rideRepo.searchDriver(any())).thenAnswer(
      (_) async => RideMatchResult.assigned(
        AssignedDriver(
          id: 'drv_1',
          name: 'Demo Captain',
          rating: 4.9,
          tripsCompleted: 100,
          vehicleModel: 'Activa',
          registrationNumber: 'TS09 XX 1111',
          vehicleType: VehicleType.bike,
          etaMinutes: 3,
          phoneMasked: '+91 ••••••1234',
          photoInitials: 'DC',
          rideOtp: '4321',
          coordinates: const LatLng(17.441, 78.441),
        ),
      ),
    );
    when(() => rideRepo.cancelSearch()).thenAnswer((_) async {});
  });

  setUpAll(() {
    registerFallbackValue(_pickup);
    registerFallbackValue(_drop);
    registerFallbackValue(_bike);
    registerFallbackValue(_fare);
    registerFallbackValue(PaymentMethod.cash);
    registerFallbackValue(<PlaceLocation>[]);
    registerFallbackValue(<LatLng>[]);
    registerFallbackValue(
      ActiveRide(
        id: 'x',
        pickup: _pickup,
        destination: _drop,
        stops: const [],
        routePoints: const [],
        vehicle: _bike,
        fare: _fare,
        paymentMethod: PaymentMethod.cash,
        status: RideLifecycleStatus.idle,
      ),
    );
  });

  RideBookingBloc buildBloc() => RideBookingBloc(
        fareRepository: fareRepo,
        rideRepository: rideRepo,
      );

  blocTest<RideBookingBloc, RideBookingState>(
    'loads fare estimates and selects recommended vehicle',
    build: buildBloc,
    act: (bloc) => bloc.add(RideBookingStarted(_args)),
    expect: () => [
      isA<RideBookingState>()
          .having((s) => s.status, 'status', RideLifecycleStatus.fareLoading),
      isA<RideBookingState>()
          .having((s) => s.status, 'status', RideLifecycleStatus.vehicleSelected)
          .having((s) => s.selectedVehicleId, 'vehicle', 'bike')
          .having((s) => s.selectedFare?.totalInr, 'fare', 66),
    ],
  );

  blocTest<RideBookingBloc, RideBookingState>(
    'errors when route polyline is missing',
    build: buildBloc,
    act: (bloc) => bloc.add(
      RideBookingStarted(
        RideBookingArgs(
          pickup: _pickup,
          destination: _drop,
          routePoints: const [],
          distanceMeters: 0,
          durationSeconds: 0,
        ),
      ),
    ),
    expect: () => [
      isA<RideBookingState>()
          .having((s) => s.status, 'status', RideLifecycleStatus.error),
    ],
  );

  blocTest<RideBookingBloc, RideBookingState>(
    'confirms booking and assigns demo driver',
    build: buildBloc,
    seed: () => RideBookingState(
      status: RideLifecycleStatus.vehicleSelected,
      pickup: _pickup,
      destination: _drop,
      routePoints: _args.routePoints,
      distanceMeters: 5000,
      durationSeconds: 600,
      fareEstimates: const [_fare],
      selectedFare: _fare,
      selectedVehicleId: 'bike',
    ),
    act: (bloc) => bloc.add(const RideBookingConfirmRequested()),
    wait: const Duration(milliseconds: 50),
    expect: () => [
      isA<RideBookingState>().having(
        (s) => s.status,
        'confirmed',
        RideLifecycleStatus.bookingConfirmed,
      ),
      isA<RideBookingState>().having(
        (s) => s.status,
        'searching',
        RideLifecycleStatus.searchingDriver,
      ),
      isA<RideBookingState>()
          .having(
            (s) => s.status,
            'assigned',
            RideLifecycleStatus.driverAssigned,
          )
          .having((s) => s.driver?.name, 'driver', 'Demo Captain'),
    ],
  );
}
