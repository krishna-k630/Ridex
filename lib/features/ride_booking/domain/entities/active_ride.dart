import 'package:equatable/equatable.dart';

import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../../home/domain/entities/vehicle_category.dart';
import 'assigned_driver.dart';
import 'fare_estimate.dart';
import 'payment_method.dart';
import 'ride_lifecycle.dart';

class ActiveRide extends Equatable {
  const ActiveRide({
    required this.id,
    required this.pickup,
    required this.destination,
    required this.stops,
    required this.routePoints,
    required this.vehicle,
    required this.fare,
    required this.paymentMethod,
    required this.status,
    this.driver,
    this.createdAt,
  });

  final String id;
  final PlaceLocation pickup;
  final PlaceLocation destination;
  final List<PlaceLocation> stops;
  final List<LatLng> routePoints;
  final VehicleCategory vehicle;
  final FareEstimate fare;
  final PaymentMethod paymentMethod;
  final RideLifecycleStatus status;
  final AssignedDriver? driver;
  final DateTime? createdAt;

  ActiveRide copyWith({
    RideLifecycleStatus? status,
    AssignedDriver? driver,
    PaymentMethod? paymentMethod,
    FareEstimate? fare,
    VehicleCategory? vehicle,
    List<LatLng>? routePoints,
    bool clearDriver = false,
  }) {
    return ActiveRide(
      id: id,
      pickup: pickup,
      destination: destination,
      stops: stops,
      routePoints: routePoints ?? this.routePoints,
      vehicle: vehicle ?? this.vehicle,
      fare: fare ?? this.fare,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      driver: clearDriver ? null : (driver ?? this.driver),
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        pickup,
        destination,
        stops,
        routePoints,
        vehicle,
        fare,
        paymentMethod,
        status,
        driver,
        createdAt,
      ];
}
