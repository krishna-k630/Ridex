import 'package:equatable/equatable.dart';

import '../../../home/domain/entities/vehicle_category.dart';
import '../../../../shared/models/lat_lng.dart';

class AssignedDriver extends Equatable {
  const AssignedDriver({
    required this.id,
    required this.name,
    required this.rating,
    required this.tripsCompleted,
    required this.vehicleModel,
    required this.registrationNumber,
    required this.vehicleType,
    required this.etaMinutes,
    required this.phoneMasked,
    required this.photoInitials,
    required this.rideOtp,
    required this.coordinates,
  });

  final String id;
  final String name;
  final double rating;
  final int tripsCompleted;
  final String vehicleModel;
  final String registrationNumber;
  final VehicleType vehicleType;
  final int etaMinutes;
  final String phoneMasked;
  final String photoInitials;
  final String rideOtp;
  final LatLng coordinates;

  AssignedDriver copyWith({
    int? etaMinutes,
    LatLng? coordinates,
  }) {
    return AssignedDriver(
      id: id,
      name: name,
      rating: rating,
      tripsCompleted: tripsCompleted,
      vehicleModel: vehicleModel,
      registrationNumber: registrationNumber,
      vehicleType: vehicleType,
      etaMinutes: etaMinutes ?? this.etaMinutes,
      phoneMasked: phoneMasked,
      photoInitials: photoInitials,
      rideOtp: rideOtp,
      coordinates: coordinates ?? this.coordinates,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        rating,
        tripsCompleted,
        vehicleModel,
        registrationNumber,
        vehicleType,
        etaMinutes,
        phoneMasked,
        photoInitials,
        rideOtp,
        coordinates,
      ];
}
