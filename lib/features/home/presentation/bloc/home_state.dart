part of 'home_bloc.dart';

enum HomeStatus { initial, loading, ready, locating, failure }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.initial,
    this.currentLocation,
    this.pickup,
    this.destination,
    this.stops = const [],
    this.categories = const [],
    this.selectedCategoryId = 'bike',
    this.recentDestinations = const [],
    this.savedHome,
    this.savedWork,
    this.offers = const [],
    this.routePoints = const [],
    this.routeDistanceMeters,
    this.routeDurationSeconds,
    this.estimatedFareInr,
    this.fareEstimates = const [],
    this.camera = const MapCamera(center: LatLng(20.5937, 78.9629), zoom: 5),
    this.message,
    this.lastOfferCode,
    this.locationPermissionDenied = false,
    this.locationPermanentlyDenied = false,
  });

  final HomeStatus status;
  final PlaceLocation? currentLocation;
  final PlaceLocation? pickup;
  final PlaceLocation? destination;
  final List<PlaceLocation> stops;
  final List<VehicleCategory> categories;
  final String selectedCategoryId;
  final List<PlaceLocation> recentDestinations;
  final SavedAddress? savedHome;
  final SavedAddress? savedWork;
  final List<PromoOffer> offers;
  final List<LatLng> routePoints;
  final int? routeDistanceMeters;
  final int? routeDurationSeconds;
  final int? estimatedFareInr;
  final List<FareEstimate> fareEstimates;
  final MapCamera camera;
  final String? message;
  final String? lastOfferCode;
  final bool locationPermissionDenied;
  final bool locationPermanentlyDenied;

  bool get hasTripReady =>
      pickup != null && destination != null && routePoints.length >= 2;

  bool get hasRouteError =>
      pickup != null &&
      destination != null &&
      routePoints.length < 2 &&
      message != null;

  FareEstimate? get selectedFareEstimate {
    for (final FareEstimate estimate in fareEstimates) {
      if (estimate.vehicle.id == selectedCategoryId) return estimate;
    }
    return fareEstimates.isEmpty ? null : fareEstimates.first;
  }

  VehicleCategory? get selectedCategory {
    for (final VehicleCategory category in categories) {
      if (category.id == selectedCategoryId) return category;
    }
    return categories.isEmpty ? null : categories.first;
  }

  String? get routeDistanceLabel {
    final int? meters = routeDistanceMeters;
    if (meters == null) return null;
    if (meters < 1000) return '$meters m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  String? get routeDurationLabel {
    final int? seconds = routeDurationSeconds;
    if (seconds == null) return null;
    final int minutes = (seconds / 60).round().clamp(1, 9999);
    return '$minutes min';
  }

  HomeState copyWith({
    HomeStatus? status,
    PlaceLocation? currentLocation,
    PlaceLocation? pickup,
    PlaceLocation? destination,
    List<PlaceLocation>? stops,
    List<VehicleCategory>? categories,
    String? selectedCategoryId,
    List<PlaceLocation>? recentDestinations,
    SavedAddress? savedHome,
    SavedAddress? savedWork,
    List<PromoOffer>? offers,
    List<LatLng>? routePoints,
    int? routeDistanceMeters,
    int? routeDurationSeconds,
    int? estimatedFareInr,
    List<FareEstimate>? fareEstimates,
    MapCamera? camera,
    String? message,
    String? lastOfferCode,
    bool? locationPermissionDenied,
    bool? locationPermanentlyDenied,
    bool clearPickup = false,
    bool clearDestination = false,
    bool clearMessage = false,
    bool clearOfferCode = false,
    bool clearSavedHome = false,
    bool clearSavedWork = false,
    bool clearRoute = false,
    bool clearCurrentLocation = false,
  }) {
    return HomeState(
      status: status ?? this.status,
      currentLocation: clearCurrentLocation
          ? null
          : (currentLocation ?? this.currentLocation),
      pickup: clearPickup ? null : (pickup ?? this.pickup),
      destination:
          clearDestination ? null : (destination ?? this.destination),
      stops: stops ?? this.stops,
      categories: categories ?? this.categories,
      selectedCategoryId: selectedCategoryId ?? this.selectedCategoryId,
      recentDestinations: recentDestinations ?? this.recentDestinations,
      savedHome: clearSavedHome ? null : (savedHome ?? this.savedHome),
      savedWork: clearSavedWork ? null : (savedWork ?? this.savedWork),
      offers: offers ?? this.offers,
      routePoints: clearRoute ? const [] : (routePoints ?? this.routePoints),
      routeDistanceMeters: clearRoute
          ? null
          : (routeDistanceMeters ?? this.routeDistanceMeters),
      routeDurationSeconds: clearRoute
          ? null
          : (routeDurationSeconds ?? this.routeDurationSeconds),
      estimatedFareInr:
          clearRoute ? null : (estimatedFareInr ?? this.estimatedFareInr),
      fareEstimates:
          clearRoute ? const [] : (fareEstimates ?? this.fareEstimates),
      camera: camera ?? this.camera,
      message: clearMessage ? null : (message ?? this.message),
      lastOfferCode:
          clearOfferCode ? null : (lastOfferCode ?? this.lastOfferCode),
      locationPermissionDenied:
          locationPermissionDenied ?? this.locationPermissionDenied,
      locationPermanentlyDenied:
          locationPermanentlyDenied ?? this.locationPermanentlyDenied,
    );
  }

  @override
  List<Object?> get props => [
        status,
        currentLocation,
        pickup,
        destination,
        stops,
        categories,
        selectedCategoryId,
        recentDestinations,
        savedHome,
        savedWork,
        offers,
        routePoints,
        routeDistanceMeters,
        routeDurationSeconds,
        estimatedFareInr,
        fareEstimates,
        camera,
        message,
        lastOfferCode,
        locationPermissionDenied,
        locationPermanentlyDenied,
      ];
}
