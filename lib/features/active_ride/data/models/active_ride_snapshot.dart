import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../../home/domain/entities/vehicle_category.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../../../ride_booking/domain/entities/assigned_driver.dart';
import '../../../ride_booking/domain/entities/fare_estimate.dart';
import '../../../ride_booking/domain/entities/payment_method.dart';
import '../../../ride_booking/domain/entities/ride_lifecycle.dart';

class ActiveRideSnapshot {
  const ActiveRideSnapshot({required this.ride});

  final ActiveRide ride;

  factory ActiveRideSnapshot.fromRide(ActiveRide ride) =>
      ActiveRideSnapshot(ride: ride);

  Map<String, dynamic> toJson() {
    final ActiveRide r = ride;
    return {
      'id': r.id,
      'pickup': r.pickup.toJson(),
      'destination': r.destination.toJson(),
      'stops': r.stops.map((e) => e.toJson()).toList(),
      'routePoints': r.routePoints
          .map((e) => {'lat': e.latitude, 'lng': e.longitude})
          .toList(),
      'vehicle': {
        'id': r.vehicle.id,
        'name': r.vehicle.name,
        'description': r.vehicle.description,
        'etaMinutes': r.vehicle.etaMinutes,
        'capacity': r.vehicle.capacity,
        'startingFareInr': r.vehicle.startingFareInr,
        'type': r.vehicle.type.name,
        'isRecommended': r.vehicle.isRecommended,
      },
      'fare': {
        'totalInr': r.fare.totalInr,
        'distanceMeters': r.fare.distanceMeters,
        'durationSeconds': r.fare.durationSeconds,
        'etaMinutes': r.fare.etaMinutes,
        'couponCode': r.fare.couponCode,
        'breakdown': {
          'baseFareInr': r.fare.breakdown.baseFareInr,
          'distanceChargeInr': r.fare.breakdown.distanceChargeInr,
          'timeChargeInr': r.fare.breakdown.timeChargeInr,
          'bookingFeeInr': r.fare.breakdown.bookingFeeInr,
          'discountInr': r.fare.breakdown.discountInr,
          'taxesInr': r.fare.breakdown.taxesInr,
          'totalInr': r.fare.breakdown.totalInr,
        },
      },
      'paymentMethod': r.paymentMethod.name,
      'status': r.status.name,
      'createdAt': r.createdAt?.toIso8601String(),
      'driver': r.driver == null
          ? null
          : {
              'id': r.driver!.id,
              'name': r.driver!.name,
              'rating': r.driver!.rating,
              'tripsCompleted': r.driver!.tripsCompleted,
              'vehicleModel': r.driver!.vehicleModel,
              'registrationNumber': r.driver!.registrationNumber,
              'vehicleType': r.driver!.vehicleType.name,
              'etaMinutes': r.driver!.etaMinutes,
              'phoneMasked': r.driver!.phoneMasked,
              'photoInitials': r.driver!.photoInitials,
              'rideOtp': r.driver!.rideOtp,
              'latitude': r.driver!.coordinates.latitude,
              'longitude': r.driver!.coordinates.longitude,
            },
    };
  }

  factory ActiveRideSnapshot.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> vehicleJson =
        json['vehicle'] as Map<String, dynamic>;
    final Map<String, dynamic> fareJson = json['fare'] as Map<String, dynamic>;
    final Map<String, dynamic> breakdown =
        fareJson['breakdown'] as Map<String, dynamic>;
    final Map<String, dynamic>? driverJson =
        json['driver'] as Map<String, dynamic>?;

    final VehicleCategory vehicle = VehicleCategory(
      id: vehicleJson['id'] as String,
      name: vehicleJson['name'] as String,
      description: vehicleJson['description'] as String,
      etaMinutes: vehicleJson['etaMinutes'] as int,
      capacity: vehicleJson['capacity'] as int,
      startingFareInr: vehicleJson['startingFareInr'] as int,
      type: VehicleType.values.firstWhere(
        (e) => e.name == vehicleJson['type'],
        orElse: () => VehicleType.bike,
      ),
      isRecommended: vehicleJson['isRecommended'] as bool? ?? false,
    );

    final FareEstimate fare = FareEstimate(
      vehicle: vehicle,
      breakdown: FareBreakdown(
        baseFareInr: breakdown['baseFareInr'] as int,
        distanceChargeInr: breakdown['distanceChargeInr'] as int,
        timeChargeInr: breakdown['timeChargeInr'] as int,
        bookingFeeInr: breakdown['bookingFeeInr'] as int,
        discountInr: breakdown['discountInr'] as int,
        taxesInr: breakdown['taxesInr'] as int,
        totalInr: breakdown['totalInr'] as int,
      ),
      distanceMeters: fareJson['distanceMeters'] as int,
      durationSeconds: fareJson['durationSeconds'] as int,
      etaMinutes: fareJson['etaMinutes'] as int,
      couponCode: fareJson['couponCode'] as String?,
    );

    AssignedDriver? driver;
    if (driverJson != null) {
      driver = AssignedDriver(
        id: driverJson['id'] as String,
        name: driverJson['name'] as String,
        rating: (driverJson['rating'] as num).toDouble(),
        tripsCompleted: driverJson['tripsCompleted'] as int,
        vehicleModel: driverJson['vehicleModel'] as String,
        registrationNumber: driverJson['registrationNumber'] as String,
        vehicleType: VehicleType.values.firstWhere(
          (e) => e.name == driverJson['vehicleType'],
          orElse: () => VehicleType.bike,
        ),
        etaMinutes: driverJson['etaMinutes'] as int,
        phoneMasked: driverJson['phoneMasked'] as String,
        photoInitials: driverJson['photoInitials'] as String,
        rideOtp: driverJson['rideOtp'] as String,
        coordinates: LatLng(
          (driverJson['latitude'] as num).toDouble(),
          (driverJson['longitude'] as num).toDouble(),
        ),
      );
    }

    final List<dynamic> routeRaw =
        json['routePoints'] as List<dynamic>? ?? const [];
    final List<LatLng> routePoints = routeRaw
        .map(
          (e) => LatLng(
            ((e as Map<String, dynamic>)['lat'] as num).toDouble(),
            (e['lng'] as num).toDouble(),
          ),
        )
        .toList();

    return ActiveRideSnapshot(
      ride: ActiveRide(
        id: json['id'] as String,
        pickup: PlaceLocation.fromJson(json['pickup'] as Map<String, dynamic>),
        destination:
            PlaceLocation.fromJson(json['destination'] as Map<String, dynamic>),
        stops: (json['stops'] as List<dynamic>? ?? const [])
            .map((e) => PlaceLocation.fromJson(e as Map<String, dynamic>))
            .toList(),
        routePoints: routePoints,
        vehicle: vehicle,
        fare: fare,
        paymentMethod: PaymentMethod.values.firstWhere(
          (e) => e.name == json['paymentMethod'],
          orElse: () => PaymentMethod.cash,
        ),
        status: RideLifecycleStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => RideLifecycleStatus.driverAssigned,
        ),
        driver: driver,
        createdAt: json['createdAt'] == null
            ? null
            : DateTime.tryParse(json['createdAt'] as String),
      ),
    );
  }
}
