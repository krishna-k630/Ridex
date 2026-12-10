import 'package:equatable/equatable.dart';

import 'lat_lng.dart';

class MapCamera extends Equatable {
  const MapCamera({
    required this.center,
    this.zoom = 14,
  });

  final LatLng center;
  final double zoom;

  MapCamera copyWith({LatLng? center, double? zoom}) {
    return MapCamera(
      center: center ?? this.center,
      zoom: zoom ?? this.zoom,
    );
  }

  @override
  List<Object?> get props => [center, zoom];
}
