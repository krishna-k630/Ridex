import 'package:equatable/equatable.dart';

import '../../../../shared/models/lat_lng.dart';

class RouteInfo extends Equatable {
  const RouteInfo({
    required this.polylinePoints,
    required this.distanceMeters,
    required this.durationSeconds,
    this.summary,
  });

  final List<LatLng> polylinePoints;
  final int distanceMeters;
  final int durationSeconds;
  final String? summary;

  double get distanceKm => distanceMeters / 1000.0;

  String get distanceLabel {
    if (distanceMeters < 1000) {
      return '$distanceMeters m';
    }
    return '${distanceKm.toStringAsFixed(1)} km';
  }

  String get durationLabel {
    final int minutes = (durationSeconds / 60).round().clamp(1, 9999);
    if (minutes < 60) {
      return '$minutes min';
    }
    final int hours = minutes ~/ 60;
    final int rem = minutes % 60;
    return rem == 0 ? '${hours}h' : '${hours}h ${rem}m';
  }

  @override
  List<Object?> get props =>
      [polylinePoints, distanceMeters, durationSeconds, summary];
}
