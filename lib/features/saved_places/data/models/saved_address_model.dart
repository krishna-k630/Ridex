import '../../../../shared/models/lat_lng.dart';
import '../../domain/entities/saved_address.dart';

class SavedAddressModel extends SavedAddress {
  const SavedAddressModel({
    required super.id,
    required super.label,
    required super.address,
    required super.coordinates,
    required super.type,
    super.placeName,
    super.placeId,
  });

  factory SavedAddressModel.fromEntity(SavedAddress entity) {
    return SavedAddressModel(
      id: entity.id,
      label: entity.label,
      address: entity.address,
      coordinates: entity.coordinates,
      type: entity.type,
      placeName: entity.placeName,
      placeId: entity.placeId,
    );
  }

  factory SavedAddressModel.fromJson(Map<String, dynamic> json) {
    return SavedAddressModel(
      id: json['id'] as String,
      label: json['label'] as String,
      address: json['address'] as String,
      coordinates: LatLng(
        (json['latitude'] as num).toDouble(),
        (json['longitude'] as num).toDouble(),
      ),
      type: SavedAddressType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => SavedAddressType.other,
      ),
      placeName: json['placeName'] as String?,
      placeId: json['placeId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'address': address,
      'latitude': coordinates.latitude,
      'longitude': coordinates.longitude,
      'type': type.name,
      'placeName': placeName,
      'placeId': placeId,
    };
  }
}
