import 'package:equatable/equatable.dart';

import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';

enum SavedAddressType { home, work, other }

class SavedAddress extends Equatable {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.address,
    required this.coordinates,
    required this.type,
    this.placeName,
    this.placeId,
  });

  final String id;
  final String label;
  final String address;
  final LatLng coordinates;
  final SavedAddressType type;
  final String? placeName;
  final String? placeId;

  PlaceLocation toPlaceLocation() {
    return PlaceLocation(
      id: placeId ?? id,
      placeId: placeId,
      name: placeName ?? label,
      address: address,
      coordinates: coordinates,
      subtitle: label,
    );
  }

  factory SavedAddress.fromPlace({
    required PlaceLocation place,
    required SavedAddressType type,
    required String label,
    String? id,
  }) {
    return SavedAddress(
      id: id ?? 'saved_${DateTime.now().millisecondsSinceEpoch}',
      label: label,
      address: place.address,
      coordinates: place.coordinates,
      type: type,
      placeName: place.name,
      placeId: place.placeId,
    );
  }

  SavedAddress copyWith({
    String? id,
    String? label,
    String? address,
    LatLng? coordinates,
    SavedAddressType? type,
    String? placeName,
    String? placeId,
  }) {
    return SavedAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      address: address ?? this.address,
      coordinates: coordinates ?? this.coordinates,
      type: type ?? this.type,
      placeName: placeName ?? this.placeName,
      placeId: placeId ?? this.placeId,
    );
  }

  @override
  List<Object?> get props =>
      [id, label, address, coordinates, type, placeName, placeId];
}
