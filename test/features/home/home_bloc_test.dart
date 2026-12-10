import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ridex_customer/features/home/data/repositories/home_repository_impl.dart';
import 'package:ridex_customer/features/home/domain/repositories/home_repository.dart';
import 'package:ridex_customer/features/home/presentation/bloc/home_bloc.dart';
import 'package:ridex_customer/features/location_search/domain/repositories/location_search_repository.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/fare_estimate.dart';
import 'package:ridex_customer/features/ride_booking/domain/entities/route_info.dart';
import 'package:ridex_customer/features/ride_booking/domain/repositories/fare_repository.dart';
import 'package:ridex_customer/features/ride_booking/domain/repositories/route_repository.dart';
import 'package:ridex_customer/features/saved_places/domain/entities/saved_address.dart';
import 'package:ridex_customer/features/saved_places/domain/repositories/saved_places_repository.dart';
import 'package:ridex_customer/services/location/geolocation_service.dart';
import 'package:ridex_customer/shared/models/lat_lng.dart';
import 'package:ridex_customer/shared/models/place_location.dart';

class _MockHomeRepo extends Mock implements HomeRepository {}

class _MockSavedRepo extends Mock implements SavedPlacesRepository {}

class _MockLocationRepo extends Mock implements LocationSearchRepository {}

class _MockRouteRepo extends Mock implements RouteRepository {}

class _MockFareRepo extends Mock implements FareRepository {}

class _MockGeo extends Mock implements GeolocationService {}

const _current = PlaceLocation(
  id: 'gps_current',
  name: 'Current spot',
  address: 'Sample Street, Sample City',
  coordinates: LatLng(17.4440, 78.4455),
);

const _pickup = PlaceLocation(
  id: 'place_a',
  name: 'Place A',
  address: 'Address A',
  coordinates: LatLng(17.4432, 78.4443),
);

const _destination = PlaceLocation(
  id: 'place_b',
  name: 'Place B',
  address: 'Address B',
  coordinates: LatLng(17.4435, 78.3772),
);

void main() {
  late _MockHomeRepo homeRepo;
  late _MockSavedRepo savedRepo;
  late _MockLocationRepo locationRepo;
  late _MockRouteRepo routeRepo;
  late _MockFareRepo fareRepo;
  late _MockGeo geo;

  setUp(() {
    homeRepo = _MockHomeRepo();
    savedRepo = _MockSavedRepo();
    locationRepo = _MockLocationRepo();
    routeRepo = _MockRouteRepo();
    fareRepo = _MockFareRepo();
    geo = _MockGeo();

    when(() => homeRepo.getVehicleCategories())
        .thenAnswer((_) async => AppVehicleCatalog.categories);
    when(() => homeRepo.getOffers())
        .thenAnswer((_) async => AppVehicleCatalog.offers);
    when(() => homeRepo.getRecentDestinations())
        .thenAnswer((_) async => const [_destination]);
    when(() => savedRepo.getSavedAddresses()).thenAnswer(
      (_) async => [
        const SavedAddress(
          id: 'saved_home',
          label: 'Home',
          address: 'Address A',
          coordinates: LatLng(17.4432, 78.4443),
          type: SavedAddressType.home,
        ),
      ],
    );
    when(() => locationRepo.getCurrentPlace())
        .thenAnswer((_) async => _current);
    when(() => locationRepo.addRecentSearch(any())).thenAnswer((_) async {});
    when(() => locationRepo.addRecentDestination(any()))
        .thenAnswer((_) async {});
    when(() => locationRepo.getRecentDestinations())
        .thenAnswer((_) async => const [_destination]);
    when(
      () => routeRepo.getDrivingRoute(
        origin: any(named: 'origin'),
        destination: any(named: 'destination'),
        waypoints: any(named: 'waypoints'),
      ),
    ).thenAnswer(
      (_) async => const RouteInfo(
        polylinePoints: [
          LatLng(17.4432, 78.4443),
          LatLng(17.4434, 78.4100),
          LatLng(17.4435, 78.3772),
        ],
        distanceMeters: 8200,
        durationSeconds: 1260,
      ),
    );
    when(
      () => fareRepo.estimateFares(
        distanceMeters: any(named: 'distanceMeters'),
        durationSeconds: any(named: 'durationSeconds'),
        couponCode: any(named: 'couponCode'),
      ),
    ).thenAnswer((_) async => const <FareEstimate>[]);
  });

  setUpAll(() {
    registerFallbackValue(_destination);
    registerFallbackValue(const LatLng(0, 0));
    registerFallbackValue(<LatLng>[]);
  });

  HomeBloc buildBloc() {
    return HomeBloc(
      homeRepository: homeRepo,
      savedPlacesRepository: savedRepo,
      locationSearchRepository: locationRepo,
      routeRepository: routeRepo,
      fareRepository: fareRepo,
      geolocationService: geo,
    );
  }

  blocTest<HomeBloc, HomeState>(
    'loads home data and sets pickup to current GPS place',
    build: buildBloc,
    act: (bloc) => bloc.add(const HomeStarted()),
    expect: () => [
      isA<HomeState>().having((s) => s.status, 'status', HomeStatus.loading),
      isA<HomeState>()
          .having((s) => s.status, 'status', HomeStatus.ready)
          .having((s) => s.categories.length, 'categories', 5),
      isA<HomeState>().having((s) => s.status, 'status', HomeStatus.locating),
      isA<HomeState>()
          .having((s) => s.status, 'status', HomeStatus.ready)
          .having((s) => s.pickup?.id, 'pickup', 'gps_current')
          .having((s) => s.currentLocation?.name, 'gps', 'Current spot'),
    ],
  );

  blocTest<HomeBloc, HomeState>(
    'updates destination and builds real route metrics',
    build: buildBloc,
    seed: () => HomeState(
      status: HomeStatus.ready,
      pickup: _pickup,
      categories: AppVehicleCatalog.categories,
      selectedCategoryId: 'bike',
    ),
    act: (bloc) => bloc.add(const HomeDestinationUpdated(_destination)),
    expect: () => [
      isA<HomeState>().having((s) => s.destination?.name, 'dest', 'Place B'),
      isA<HomeState>()
          .having((s) => s.routePoints.length, 'route points', 3)
          .having((s) => s.routeDistanceMeters, 'distance', 8200)
          .having((s) => s.estimatedFareInr, 'fare', isNotNull),
    ],
  );

  blocTest<HomeBloc, HomeState>(
    'swaps pickup and destination',
    build: buildBloc,
    seed: () => const HomeState(
      status: HomeStatus.ready,
      pickup: _pickup,
      destination: _destination,
    ),
    act: (bloc) => bloc.add(const HomeLocationsSwapped()),
    expect: () => [
      isA<HomeState>()
          .having((s) => s.pickup?.name, 'pickup', 'Place B')
          .having((s) => s.destination?.name, 'dest', 'Place A'),
      isA<HomeState>().having(
        (s) => s.routePoints.length,
        'route after swap',
        3,
      ),
    ],
  );
}
