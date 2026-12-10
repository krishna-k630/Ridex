import 'dart:convert';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../services/storage/local_storage_service.dart';
import '../../../../shared/models/place_location.dart';

abstract class LocationSearchLocalDataSource {
  Future<List<PlaceLocation>> getRecentSearches();
  Future<void> addRecentSearch(PlaceLocation place);
  Future<List<PlaceLocation>> getRecentDestinations();
  Future<void> addRecentDestination(PlaceLocation place);
}

class LocationSearchLocalDataSourceImpl
    implements LocationSearchLocalDataSource {
  LocationSearchLocalDataSourceImpl(this._localStorage);

  final LocalStorageService _localStorage;

  @override
  Future<List<PlaceLocation>> getRecentSearches() async {
    return _readList(StorageKeys.recentSearches);
  }

  @override
  Future<void> addRecentSearch(PlaceLocation place) async {
    await _pushUnique(StorageKeys.recentSearches, place);
  }

  @override
  Future<List<PlaceLocation>> getRecentDestinations() async {
    return _readList(StorageKeys.recentDestinations);
  }

  @override
  Future<void> addRecentDestination(PlaceLocation place) async {
    await _pushUnique(StorageKeys.recentDestinations, place);
  }

  Future<List<PlaceLocation>> _readList(String key) async {
    final String? raw = _localStorage.getString(key);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => PlaceLocation.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      throw const CacheException('Unable to read location history');
    }
  }

  Future<void> _pushUnique(String key, PlaceLocation place) async {
    final List<PlaceLocation> current = await _readList(key);
    current.removeWhere(
      (e) =>
          e.id == place.id ||
          (place.placeId != null && e.placeId == place.placeId) ||
          e.name == place.name,
    );
    current.insert(0, place);
    final List<PlaceLocation> trimmed = current.take(8).toList();
    await _localStorage.setString(
      key,
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
    );
  }
}
