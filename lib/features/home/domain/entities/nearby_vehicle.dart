import 'package:equatable/equatable.dart';

import '../../../../shared/models/lat_lng.dart';
import 'vehicle_category.dart';

class NearbyVehicle extends Equatable {
  const NearbyVehicle({
    required this.id,
    required this.type,
    required this.coordinates,
    required this.headingDegrees,
  });

  final String id;
  final VehicleType type;
  final LatLng coordinates;
  final double headingDegrees;

  NearbyVehicle copyWith({
    LatLng? coordinates,
    double? headingDegrees,
  }) {
    return NearbyVehicle(
      id: id,
      type: type,
      coordinates: coordinates ?? this.coordinates,
      headingDegrees: headingDegrees ?? this.headingDegrees,
    );
  }

  @override
  List<Object?> get props => [id, type, coordinates, headingDegrees];
}
