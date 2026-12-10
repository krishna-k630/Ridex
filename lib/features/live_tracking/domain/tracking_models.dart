import 'package:equatable/equatable.dart';

import '../../../core/utils/polyline_decoder.dart';
import '../../../services/realtime/location_update_parser.dart';
import '../../../shared/map_motion/location_sample.dart';
import '../../../shared/map_motion/tracking_session_manager.dart';
import '../../../shared/models/lat_lng.dart';

/// Pickup or drop pin from a Trackzen snapshot.
class TrackingPlace extends Equatable {
  const TrackingPlace({
    required this.lat,
    required this.lng,
    this.name,
    this.address,
  });

  final double lat;
  final double lng;
  final String? name;
  final String? address;

  LatLng get coordinates => LatLng(lat, lng);

  String get label {
    final String? named = name?.trim();
    if (named != null && named.isNotEmpty) return named;
    final String? line = address?.trim();
    if (line != null && line.isNotEmpty) return line;
    return '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
  }

  factory TrackingPlace.fromDynamic(dynamic data) {
    final Map<String, dynamic>? map = asStringKeyMap(data);
    if (map == null) {
      throw const FormatException('Tracking place is not an object');
    }
    final double? lat = toDouble(map['lat'] ?? map['latitude']);
    final double? lng = toDouble(map['lng'] ?? map['longitude']);
    if (lat == null || lng == null) {
      throw const FormatException('Tracking place is missing lat/lng');
    }
    return TrackingPlace(
      lat: lat,
      lng: lng,
      name: map['name']?.toString(),
      address: map['address']?.toString(),
    );
  }

  @override
  List<Object?> get props => [lat, lng, name, address];
}

/// Partner GPS sample from `latestLocation` or a flat `location:update`.
class PartnerLocation extends Equatable {
  const PartnerLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.heading,
    required this.speed,
    required this.timestamp,
    this.receivedAt,
    this.sequence,
    this.captainId,
    this.hasHeading = true,
    this.hasSpeed = true,
  });

  final double latitude;
  final double longitude;
  final double accuracy;
  final double heading;
  final double speed;
  final DateTime timestamp;
  final String? receivedAt;
  final int? sequence;
  final String? captainId;
  final bool hasHeading;
  final bool hasSpeed;

  LatLng get coordinates => LatLng(latitude, longitude);

  LocationSample toSample({required DateTime arrivedAt, String? orderId}) =>
      LocationSample(
        position: coordinates,
        timestamp: timestamp,
        receivedAt: arrivedAt,
        rideId: orderId,
        captainId: captainId,
        headingDegrees: hasHeading ? heading : null,
        speedMps: hasSpeed ? speed : null,
        accuracyMeters: accuracy,
        sequence: sequence,
      );

  /// Backend speed is m/s.
  double get speedKmh => speed * 3.6;

  String get speedLabel => '${speedKmh.toStringAsFixed(1)} km/h';

  factory PartnerLocation.fromDynamic(dynamic data) {
    final ParsedPartnerLocation? parsed = parsePartnerLocation(data);
    if (parsed == null) {
      throw const FormatException(
        'Partner location is missing latitude/longitude',
      );
    }
    final Map<String, dynamic>? map = asStringKeyMap(
      data is List && data.isNotEmpty ? data.first : data,
    );
    return PartnerLocation(
      latitude: parsed.coordinates.latitude,
      longitude: parsed.coordinates.longitude,
      accuracy: parsed.accuracyMeters,
      heading: parsed.headingDegrees,
      speed: parsed.speedMps,
      timestamp: parsed.timestamp,
      receivedAt: map?['receivedAt']?.toString(),
      sequence: parsed.sequence,
      captainId: parsed.captainId,
      hasHeading: parsed.hasHeading,
      hasSpeed: parsed.hasSpeed,
    );
  }

  @override
  List<Object?> get props => [
    latitude,
    longitude,
    accuracy,
    heading,
    speed,
    timestamp,
    receivedAt,
    sequence,
    captainId,
  ];
}

/// Decoded `/generate-route` payload.
class RoadRoute extends Equatable {
  const RoadRoute({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.points,
  });

  final int distanceMeters;
  final int durationSeconds;
  final List<LatLng> points;

  String get distanceLabel =>
      '${(distanceMeters / 1000).toStringAsFixed(2)} km';

  String get etaLabel {
    final int minutes = (durationSeconds / 60).ceil();
    return '$minutes min';
  }

  factory RoadRoute.fromResponse(dynamic data) {
    final Map<String, dynamic> root = asStringKeyMap(data) ?? {};
    final Map<String, dynamic> route = asStringKeyMap(root['route']) ?? root;
    final String encoded = (route['encodedPolyline'] as String?)?.trim() ?? '';
    final List<LatLng> points = encoded.isEmpty
        ? const []
        : PolylineDecoder.decode(encoded);
    return RoadRoute(
      distanceMeters: toInt(route['distanceMeters']) ?? 0,
      durationSeconds: parseDurationSeconds(route['duration']),
      points: points,
    );
  }

  @override
  List<Object?> get props => [distanceMeters, durationSeconds, points];
}

/// Full customer tracking snapshot.
class TrackingOrder extends Equatable {
  const TrackingOrder({
    required this.orderId,
    this.customerId,
    this.deliveryPartnerId,
    this.status,
    this.source,
    this.destination,
    this.latestLocation,
  });

  final String orderId;
  final String? customerId;
  final String? deliveryPartnerId;
  final String? status;
  final TrackingPlace? source;
  final TrackingPlace? destination;
  final PartnerLocation? latestLocation;

  factory TrackingOrder.fromSnapshot(dynamic data) {
    final Map<String, dynamic> map = asStringKeyMap(data) ?? {};
    PartnerLocation? latest;
    if (map['latestLocation'] != null) {
      latest = PartnerLocation.fromDynamic(map['latestLocation']);
    }
    return TrackingOrder(
      orderId: (map['orderId'] ?? '').toString(),
      customerId: map['customerId']?.toString(),
      deliveryPartnerId: map['deliveryPartnerId']?.toString(),
      status: map['status']?.toString(),
      source: map['source'] == null
          ? null
          : TrackingPlace.fromDynamic(map['source']),
      destination: map['destination'] == null
          ? null
          : TrackingPlace.fromDynamic(map['destination']),
      latestLocation: latest,
    );
  }

  @override
  List<Object?> get props => [
    orderId,
    customerId,
    deliveryPartnerId,
    status,
    source,
    destination,
    latestLocation,
  ];
}

/// `location:update` envelope: `{ orderId, status, latestLocation }`.
class LocationUpdateEnvelope extends Equatable {
  const LocationUpdateEnvelope({
    required this.orderId,
    this.status,
    this.captainId,
    required this.latestLocation,
  });

  final String orderId;
  final String? status;
  final String? captainId;
  final PartnerLocation latestLocation;

  factory LocationUpdateEnvelope.fromDynamic(dynamic data) {
    final Map<String, dynamic> map = asStringKeyMap(data) ?? {};
    final dynamic nested = map['latestLocation'];
    final PartnerLocation location = PartnerLocation.fromDynamic(
      nested ?? data,
    );
    return LocationUpdateEnvelope(
      orderId: (map['orderId'] ?? '').toString(),
      status: map['status']?.toString(),
      captainId:
          (map['deliveryPartnerId'] ?? map['captainId'])?.toString() ??
          location.captainId,
      latestLocation: location,
    );
  }

  @override
  List<Object?> get props => [orderId, status, captainId, latestLocation];
}

int parseDurationSeconds(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  final String raw = value?.toString().trim().toLowerCase() ?? '';
  if (raw.isEmpty) return 0;
  final String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  return int.tryParse(digits) ?? 0;
}

Map<String, dynamic>? asStringKeyMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }
  return null;
}

double? toDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int? toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}

/// Map stage for a Trackzen order status string.
TrackingStage trackingStageForOrderStatus(String? status) {
  final String value = (status ?? '').toLowerCase();
  if (value.contains('cancel')) return TrackingStage.cancelled;
  if (value.contains('complete') || value.contains('delivered')) {
    return TrackingStage.completed;
  }
  if (value.contains('start') ||
      value.contains('progress') ||
      value.contains('picked') ||
      value.contains('drop') ||
      value.contains('destination')) {
    return TrackingStage.toDestination;
  }
  if (value.contains('arriv')) return TrackingStage.atPickup;
  return TrackingStage.toPickup;
}
