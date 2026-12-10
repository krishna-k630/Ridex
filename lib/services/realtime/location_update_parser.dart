import '../../shared/models/lat_lng.dart';

/// Flat partner GPS payload from the Trackzen gateway:
///
/// ```
/// {
///   latitude: 17.498051,
///   longitude: 78.3803256,
///   accuracy: 10.02,
///   heading: 89.96,
///   speed: 0.10,
///   timestamp: 1796798228896,          // epoch milliseconds
///   receivedAt: '2026-12-09T06:37:08.833Z'
/// }
/// ```
///
/// `orderId` is optional — the joined room supplies it when absent.
class ParsedPartnerLocation {
  const ParsedPartnerLocation({
    required this.coordinates,
    required this.headingDegrees,
    required this.speedMps,
    required this.accuracyMeters,
    required this.timestamp,
    this.orderId,
    this.captainId,
    this.sequence,
    this.hasHeading = true,
    this.hasSpeed = true,
  });

  final LatLng coordinates;
  final double headingDegrees;
  final double speedMps;
  final double accuracyMeters;
  final DateTime timestamp;
  final String? orderId;

  /// `deliveryPartnerId` / `captainId` when the publisher sends it.
  final String? captainId;

  /// Publisher sequence (`sequence` / `seq`), when sent.
  final int? sequence;
  final bool hasHeading;
  final bool hasSpeed;
}

ParsedPartnerLocation? parsePartnerLocation(dynamic data) {
  final dynamic unwrapped = data is List && data.isNotEmpty ? data.first : data;
  final Map<String, dynamic>? map = _asMap(unwrapped);
  if (map == null) return null;
  final Map<String, dynamic> gps = _asMap(map['latestLocation']) ?? map;

  final double? lat = _toDouble(gps['latitude'] ?? gps['lat']);
  final double? lng = _toDouble(gps['longitude'] ?? gps['lng'] ?? gps['lon']);
  if (lat == null || lng == null) return null;
  if (lat.abs() > 90 || lng.abs() > 180) return null;

  final String? orderId =
      (map['orderId'] ?? map['rideId'] ?? map['deliveryId'] ?? gps['orderId'])
          ?.toString();

  final String? captainId =
      (map['deliveryPartnerId'] ??
              map['captainId'] ??
              map['partnerId'] ??
              map['driverId'] ??
              gps['deliveryPartnerId'] ??
              gps['captainId'])
          ?.toString();
  final double? heading = _toDouble(gps['heading'] ?? gps['headingDegrees']);
  final double? speed = _toDouble(gps['speed'] ?? gps['speedMps']);
  final dynamic rawSeq =
      gps['sequence'] ?? gps['seq'] ?? map['sequence'] ?? map['seq'];
  final int? sequence = rawSeq is num
      ? rawSeq.toInt()
      : (rawSeq is String ? int.tryParse(rawSeq) : null);

  return ParsedPartnerLocation(
    coordinates: LatLng(lat, lng),
    headingDegrees: heading ?? 0,
    speedMps: speed ?? 0,
    hasHeading: heading != null && heading >= 0 && heading <= 360,
    hasSpeed: speed != null && speed >= 0,
    sequence: sequence,
    captainId: (captainId == null || captainId.trim().isEmpty)
        ? null
        : captainId,
    accuracyMeters: _toDouble(gps['accuracy'] ?? gps['accuracyMeters']) ?? 0,
    timestamp:
        parseRealtimeTimestamp(gps['timestamp']) ??
        parseRealtimeTimestamp(gps['receivedAt']) ??
        DateTime.now(),
    orderId: (orderId == null || orderId.trim().isEmpty) ? null : orderId,
  );
}

/// Epoch milliseconds, epoch seconds, or ISO-8601.
DateTime? parseRealtimeTimestamp(dynamic value) {
  if (value == null) return null;
  if (value is num) return _fromEpoch(value.round());
  if (value is String) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final int? asInt = int.tryParse(trimmed);
    if (asInt != null) return _fromEpoch(asInt);
    return DateTime.tryParse(trimmed);
  }
  return null;
}

DateTime? _fromEpoch(int n) {
  if (n <= 0) return null;
  // 13-digit values are milliseconds (e.g. 1796798228896).
  if (n >= 1000000000000) {
    return DateTime.fromMillisecondsSinceEpoch(n, isUtc: true);
  }
  // 10-digit values are seconds.
  if (n >= 1000000000) {
    return DateTime.fromMillisecondsSinceEpoch(n * 1000, isUtc: true);
  }
  return null;
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }
  return null;
}

double? _toDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
