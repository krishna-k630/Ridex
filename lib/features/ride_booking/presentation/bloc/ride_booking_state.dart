part of 'ride_booking_bloc.dart';

class RideBookingState extends Equatable {
  const RideBookingState({
    this.status = RideLifecycleStatus.idle,
    this.pickup,
    this.destination,
    this.stops = const [],
    this.routePoints = const [],
    this.distanceMeters,
    this.durationSeconds,
    this.fareEstimates = const [],
    this.selectedVehicleId,
    this.selectedFare,
    this.paymentMethod = PaymentMethod.cash,
    this.couponCode,
    this.activeRide,
    this.driver,
    this.camera = const MapCamera(center: LatLng(20.5937, 78.9629), zoom: 5),
    this.confirming = false,
    this.message,
  });

  final RideLifecycleStatus status;
  final PlaceLocation? pickup;
  final PlaceLocation? destination;
  final List<PlaceLocation> stops;
  final List<LatLng> routePoints;
  final int? distanceMeters;
  final int? durationSeconds;
  final List<FareEstimate> fareEstimates;
  final String? selectedVehicleId;
  final FareEstimate? selectedFare;
  final PaymentMethod paymentMethod;
  final String? couponCode;
  final ActiveRide? activeRide;
  final AssignedDriver? driver;
  final MapCamera camera;
  final bool confirming;
  final String? message;

  bool get canConfirm =>
      selectedFare != null &&
      pickup != null &&
      destination != null &&
      !confirming &&
      (status == RideLifecycleStatus.vehicleSelected ||
          status == RideLifecycleStatus.fareCalculated);

  String? get distanceLabel {
    final int? meters = distanceMeters;
    if (meters == null) return null;
    if (meters < 1000) return '$meters m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  String? get durationLabel {
    final int? seconds = durationSeconds;
    if (seconds == null) return null;
    final int minutes = (seconds / 60).round().clamp(1, 9999);
    return '$minutes min';
  }

  RideBookingState copyWith({
    RideLifecycleStatus? status,
    PlaceLocation? pickup,
    PlaceLocation? destination,
    List<PlaceLocation>? stops,
    List<LatLng>? routePoints,
    int? distanceMeters,
    int? durationSeconds,
    List<FareEstimate>? fareEstimates,
    String? selectedVehicleId,
    FareEstimate? selectedFare,
    PaymentMethod? paymentMethod,
    String? couponCode,
    ActiveRide? activeRide,
    AssignedDriver? driver,
    MapCamera? camera,
    bool? confirming,
    String? message,
    bool clearRide = false,
    bool clearDriver = false,
    bool clearMessage = false,
    bool clearSelectedFare = false,
  }) {
    return RideBookingState(
      status: status ?? this.status,
      pickup: pickup ?? this.pickup,
      destination: destination ?? this.destination,
      stops: stops ?? this.stops,
      routePoints: routePoints ?? this.routePoints,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      fareEstimates: fareEstimates ?? this.fareEstimates,
      selectedVehicleId: selectedVehicleId ?? this.selectedVehicleId,
      selectedFare:
          clearSelectedFare ? null : (selectedFare ?? this.selectedFare),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      couponCode: couponCode ?? this.couponCode,
      activeRide: clearRide ? null : (activeRide ?? this.activeRide),
      driver: clearDriver ? null : (driver ?? this.driver),
      camera: camera ?? this.camera,
      confirming: confirming ?? this.confirming,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [
        status,
        pickup,
        destination,
        stops,
        routePoints,
        distanceMeters,
        durationSeconds,
        fareEstimates,
        selectedVehicleId,
        selectedFare,
        paymentMethod,
        couponCode,
        activeRide,
        driver,
        camera,
        confirming,
        message,
      ];
}
