import 'package:equatable/equatable.dart';

import '../../../../shared/map_motion/location_sample.dart';
import '../../../../shared/models/lat_lng.dart';

class DriverPose extends Equatable {
  const DriverPose({
    required this.coordinates,
    required this.headingDegrees,
    required this.updatedAt,
    required this.sequence,
    this.speedMps = 0,
    this.accuracyMeters = 12,
    this.remainingMeters,
    this.etaSeconds,
    this.sample,
  });

  final LatLng coordinates;
  final double headingDegrees;
  final DateTime updatedAt;
  final int sequence;
  final double speedMps;
  final double accuracyMeters;
  final int? remainingMeters;
  final int? etaSeconds;

  /// The accepted fix behind this pose, for the live map.
  final LocationSample? sample;

  String? get remainingLabel {
    final int? meters = remainingMeters;
    if (meters == null) return null;
    if (meters < 1000) return '$meters m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  String? get etaLabel {
    final int? seconds = etaSeconds;
    if (seconds == null) return null;
    final int minutes = (seconds / 60).round().clamp(1, 999);
    return '$minutes min';
  }

  @override
  List<Object?> get props => [
    coordinates,
    headingDegrees,
    updatedAt,
    sequence,
    speedMps,
    accuracyMeters,
    remainingMeters,
    etaSeconds,
    sample,
  ];
}
