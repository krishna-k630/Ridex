import 'package:equatable/equatable.dart';

import 'lat_lng.dart';

class PlaceLocation extends Equatable {
  const PlaceLocation({
    required this.id,
    required this.name,
    required this.address,
    required this.coordinates,
    this.subtitle,
    this.placeId,
  });

  final String id;
  final String name;
  final String address;
  final LatLng coordinates;
  final String? subtitle;
  final String? placeId;

  String get shortLabel => name;

  bool isSamePointAs(PlaceLocation other, {double epsilon = 0.00008}) {
    return (coordinates.latitude - other.coordinates.latitude).abs() <
            epsilon &&
        (coordinates.longitude - other.coordinates.longitude).abs() < epsilon;
  }

  PlaceLocation copyWith({
    String? id,
    String? name,
    String? address,
    LatLng? coordinates,
    String? subtitle,
    String? placeId,
  }) {
    return PlaceLocation(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      coordinates: coordinates ?? this.coordinates,
      subtitle: subtitle ?? this.subtitle,
      placeId: placeId ?? this.placeId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
        'latitude': coordinates.latitude,
        'longitude': coordinates.longitude,
        'subtitle': subtitle,
        'placeId': placeId,
      };

  factory PlaceLocation.fromJson(Map<String, dynamic> json) {
    return PlaceLocation(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String,
      coordinates: LatLng(
        (json['latitude'] as num).toDouble(),
        (json['longitude'] as num).toDouble(),
      ),
      subtitle: json['subtitle'] as String?,
      placeId: json['placeId'] as String?,
    );
  }

  @override
  List<Object?> get props =>
      [id, name, address, coordinates, subtitle, placeId];
}
