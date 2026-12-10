import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../services/location/geolocation_service.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/map_camera.dart';
import '../../../../shared/models/place_location.dart';
import '../../../location_search/domain/repositories/location_search_repository.dart';
import '../../../ride_booking/domain/entities/fare_estimate.dart';
import '../../../ride_booking/domain/entities/route_info.dart';
import '../../../ride_booking/domain/repositories/fare_repository.dart';
import '../../../ride_booking/domain/repositories/route_repository.dart';
import '../../../saved_places/domain/entities/saved_address.dart';
import '../../../saved_places/domain/repositories/saved_places_repository.dart';
import '../../domain/entities/promo_offer.dart';
import '../../domain/entities/vehicle_category.dart';
import '../../domain/repositories/home_repository.dart';

part 'home_event.dart';
part 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({
    required HomeRepository homeRepository,
    required SavedPlacesRepository savedPlacesRepository,
    required LocationSearchRepository locationSearchRepository,
    required RouteRepository routeRepository,
    required FareRepository fareRepository,
    required GeolocationService geolocationService,
  })  : _homeRepository = homeRepository,
        _savedPlacesRepository = savedPlacesRepository,
        _locationSearchRepository = locationSearchRepository,
        _routeRepository = routeRepository,
        _fareRepository = fareRepository,
        _geolocationService = geolocationService,
        super(const HomeState()) {
    on<HomeStarted>(_onStarted);
    on<HomeRefreshed>(_onStarted);
    on<HomeCategorySelected>(_onCategorySelected);
    on<HomePickupUpdated>(_onPickupUpdated);
    on<HomeDestinationUpdated>(_onDestinationUpdated);
    on<HomeStopAdded>(_onStopAdded);
    on<HomeStopRemoved>(_onStopRemoved);
    on<HomeLocationsSwapped>(_onLocationsSwapped);
    on<HomeCameraMoved>(_onCameraMoved);
    on<HomeRecenterRequested>(_onRecenter);
    on<HomeOfferTapped>(_onOfferTapped);
    on<HomeClearTripSelection>(_onClearTrip);
    on<HomeOpenLocationSettingsRequested>(_onOpenSettings);
  }

  final HomeRepository _homeRepository;
  final SavedPlacesRepository _savedPlacesRepository;
  final LocationSearchRepository _locationSearchRepository;
  final RouteRepository _routeRepository;
  final FareRepository _fareRepository;
  final GeolocationService _geolocationService;

  Future<void> _onStarted(HomeEvent event, Emitter<HomeState> emit) async {
    emit(
      state.copyWith(
        status: HomeStatus.loading,
        clearMessage: true,
        locationPermissionDenied: false,
        locationPermanentlyDenied: false,
      ),
    );

    try {
      final catalog = await Future.wait([
        _homeRepository.getVehicleCategories(),
        _homeRepository.getOffers(),
        _homeRepository.getRecentDestinations(),
        _savedPlacesRepository.getSavedAddresses(),
      ]);

      final List<VehicleCategory> categories =
          catalog[0] as List<VehicleCategory>;
      final List<PromoOffer> offers = catalog[1] as List<PromoOffer>;
      final List<PlaceLocation> recent = catalog[2] as List<PlaceLocation>;
      final List<SavedAddress> saved = catalog[3] as List<SavedAddress>;

      SavedAddress? home;
      SavedAddress? work;
      for (final SavedAddress address in saved) {
        if (address.type == SavedAddressType.home) home = address;
        if (address.type == SavedAddressType.work) work = address;
      }

      // Show Home immediately — never block the shell on GPS/plugins.
      emit(
        state.copyWith(
          categories: categories,
          offers: offers,
          recentDestinations: recent,
          savedHome: home,
          savedWork: work,
          clearSavedHome: home == null,
          clearSavedWork: work == null,
          status: HomeStatus.ready,
        ),
      );

      try {
        emit(state.copyWith(status: HomeStatus.locating, clearMessage: true));
        final PlaceLocation current =
            await _locationSearchRepository.getCurrentPlace();
        final PlaceLocation pickup = state.pickup ?? current;
        emit(
          state.copyWith(
            status: HomeStatus.ready,
            currentLocation: current,
            pickup: pickup,
            camera: MapCamera(center: current.coordinates, zoom: 15.2),
            locationPermissionDenied: false,
            locationPermanentlyDenied: false,
          ),
        );
        await _refreshRoute(emit);
      } on PermissionFailure catch (failure) {
        final bool permanent =
            failure.message.toLowerCase().contains('permanently');
        emit(
          state.copyWith(
            status: HomeStatus.ready,
            message: failure.message,
            locationPermissionDenied: true,
            locationPermanentlyDenied: permanent,
          ),
        );
      } catch (_) {
        emit(
          state.copyWith(
            status: HomeStatus.ready,
            message:
                'Unable to read GPS right now. You can set pickup manually.',
            locationPermissionDenied: true,
          ),
        );
      }
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: HomeStatus.failure,
          message: failure.message,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: HomeStatus.failure,
          message: 'Unable to load home. Please retry.',
        ),
      );
    }
  }

  void _onCategorySelected(
    HomeCategorySelected event,
    Emitter<HomeState> emit,
  ) {
    FareEstimate? match;
    for (final FareEstimate estimate in state.fareEstimates) {
      if (estimate.vehicle.id == event.categoryId) {
        match = estimate;
        break;
      }
    }
    emit(
      state.copyWith(
        selectedCategoryId: event.categoryId,
        estimatedFareInr: match?.totalInr ??
            (state.routeDistanceMeters == null
                ? null
                : _estimateFare(
                    distanceMeters: state.routeDistanceMeters!,
                    categoryId: event.categoryId,
                  )),
      ),
    );
  }

  Future<void> _onPickupUpdated(
    HomePickupUpdated event,
    Emitter<HomeState> emit,
  ) async {
    if (state.destination != null &&
        event.place.isSamePointAs(state.destination!)) {
      emit(
        state.copyWith(
          message: 'Pickup and destination cannot be the same place.',
        ),
      );
      return;
    }
    await _locationSearchRepository.addRecentSearch(event.place);
    emit(
      state.copyWith(
        pickup: event.place,
        camera: MapCamera(center: event.place.coordinates, zoom: 15),
        clearMessage: true,
      ),
    );
    await _refreshRoute(emit);
  }

  Future<void> _onDestinationUpdated(
    HomeDestinationUpdated event,
    Emitter<HomeState> emit,
  ) async {
    if (state.pickup != null && event.place.isSamePointAs(state.pickup!)) {
      emit(
        state.copyWith(
          message: 'Pickup and destination cannot be the same place.',
        ),
      );
      return;
    }
    await _locationSearchRepository.addRecentDestination(event.place);
    await _locationSearchRepository.addRecentSearch(event.place);
    final List<PlaceLocation> recent =
        await _locationSearchRepository.getRecentDestinations();
    emit(
      state.copyWith(
        destination: event.place,
        recentDestinations: recent,
        camera: MapCamera(center: event.place.coordinates, zoom: 14.5),
        clearMessage: true,
      ),
    );
    await _refreshRoute(emit);
  }

  Future<void> _onStopAdded(
    HomeStopAdded event,
    Emitter<HomeState> emit,
  ) async {
    if (state.stops.length >= 2) {
      emit(state.copyWith(message: 'You can add up to 2 stops.'));
      return;
    }
    final List<PlaceLocation> next = [...state.stops, event.place];
    await _locationSearchRepository.addRecentSearch(event.place);
    emit(state.copyWith(stops: next, clearMessage: true));
    await _refreshRoute(emit);
  }

  Future<void> _onStopRemoved(
    HomeStopRemoved event,
    Emitter<HomeState> emit,
  ) async {
    if (event.index < 0 || event.index >= state.stops.length) return;
    final List<PlaceLocation> next = [...state.stops]..removeAt(event.index);
    emit(state.copyWith(stops: next));
    await _refreshRoute(emit);
  }

  Future<void> _onLocationsSwapped(
    HomeLocationsSwapped event,
    Emitter<HomeState> emit,
  ) async {
    final PlaceLocation? pickup = state.destination;
    final PlaceLocation? destination = state.pickup;
    emit(
      state.copyWith(
        pickup: pickup,
        destination: destination,
        clearPickup: pickup == null,
        clearDestination: destination == null,
        stops: state.stops.reversed.toList(),
      ),
    );
    await _refreshRoute(emit);
  }

  void _onCameraMoved(HomeCameraMoved event, Emitter<HomeState> emit) {
    emit(state.copyWith(camera: event.camera));
  }

  Future<void> _onRecenter(
    HomeRecenterRequested event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(status: HomeStatus.locating, clearMessage: true));
    try {
      final PlaceLocation current =
          await _locationSearchRepository.getCurrentPlace();
      emit(
        state.copyWith(
          status: HomeStatus.ready,
          currentLocation: current,
          pickup: state.pickup ?? current,
          camera: MapCamera(center: current.coordinates, zoom: 15.2),
          locationPermissionDenied: false,
          locationPermanentlyDenied: false,
        ),
      );
    } on PermissionFailure catch (failure) {
      emit(
        state.copyWith(
          status: HomeStatus.ready,
          message: failure.message,
          locationPermissionDenied: true,
          locationPermanentlyDenied:
              failure.message.toLowerCase().contains('permanently'),
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: HomeStatus.ready,
          message: failure.message,
        ),
      );
    }
  }

  void _onOfferTapped(HomeOfferTapped event, Emitter<HomeState> emit) {
    emit(
      state.copyWith(
        lastOfferCode: event.offer.code,
        message: 'Coupon ${event.offer.code} saved for booking',
      ),
    );
  }

  void _onClearTrip(HomeClearTripSelection event, Emitter<HomeState> emit) {
    emit(
      state.copyWith(
        clearDestination: true,
        stops: const [],
        clearRoute: true,
        clearOfferCode: true,
        clearMessage: true,
        fareEstimates: const [],
      ),
    );
  }

  Future<void> _onOpenSettings(
    HomeOpenLocationSettingsRequested event,
    Emitter<HomeState> emit,
  ) async {
    await _geolocationService.openAppSettings();
  }

  Future<void> _refreshRoute(Emitter<HomeState> emit) async {
    final PlaceLocation? pickup = state.pickup;
    final PlaceLocation? destination = state.destination;
    if (pickup == null || destination == null) {
      if (state.routePoints.isNotEmpty ||
          state.routeDistanceMeters != null ||
          state.estimatedFareInr != null) {
        emit(state.copyWith(clearRoute: true));
      }
      return;
    }

    try {
      final RouteInfo route = await _routeRepository.getDrivingRoute(
        origin: pickup.coordinates,
        destination: destination.coordinates,
        waypoints: state.stops.map((e) => e.coordinates).toList(),
      );
      final LatLng boundsCenter = _boundsCenter(route.polylinePoints);

      List<FareEstimate> estimates = const [];
      try {
        estimates = await _fareRepository.estimateFares(
          distanceMeters: route.distanceMeters,
          durationSeconds: route.durationSeconds,
          couponCode: state.lastOfferCode,
        );
      } on Failure {
        // Keep lightweight fallback fare if fare service fails.
      }

      FareEstimate? selected;
      for (final FareEstimate estimate in estimates) {
        if (estimate.vehicle.id == state.selectedCategoryId) {
          selected = estimate;
          break;
        }
      }
      selected ??= estimates.isEmpty ? null : estimates.first;

      emit(
        state.copyWith(
          routePoints: route.polylinePoints,
          routeDistanceMeters: route.distanceMeters,
          routeDurationSeconds: route.durationSeconds,
          fareEstimates: estimates,
          selectedCategoryId: selected?.vehicle.id ?? state.selectedCategoryId,
          estimatedFareInr: selected?.totalInr ??
              _estimateFare(
                distanceMeters: route.distanceMeters,
                categoryId: state.selectedCategoryId,
              ),
          camera: MapCamera(center: boundsCenter, zoom: 12.8),
          clearMessage: true,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          clearRoute: true,
          fareEstimates: const [],
          message: failure.message,
        ),
      );
    }
  }

  LatLng _boundsCenter(List<LatLng> points) {
    if (points.isEmpty) {
      return state.camera.center;
    }
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    for (final LatLng p in points) {
      minLat = minLat < p.latitude ? minLat : p.latitude;
      maxLat = maxLat > p.latitude ? maxLat : p.latitude;
      minLng = minLng < p.longitude ? minLng : p.longitude;
      maxLng = maxLng > p.longitude ? maxLng : p.longitude;
    }
    return LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
  }

  /// Simulated fare using real route distance until pricing backend exists.
  int _estimateFare({
    required int distanceMeters,
    required String categoryId,
  }) {
    final double km = distanceMeters / 1000.0;
    final double base = switch (categoryId) {
      'bike' => 18,
      'auto' => 28,
      'mini_cab' => 48,
      'sedan' => 65,
      'suv' => 85,
      _ => 30,
    };
    final double perKm = switch (categoryId) {
      'bike' => 6.5,
      'auto' => 11,
      'mini_cab' => 14,
      'sedan' => 18,
      'suv' => 22,
      _ => 12,
    };
    return (base + km * perKm).round().clamp(29, 9999);
  }
}
