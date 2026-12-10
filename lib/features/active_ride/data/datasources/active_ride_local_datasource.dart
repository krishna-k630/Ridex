import 'dart:convert';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../services/storage/local_storage_service.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../models/active_ride_snapshot.dart';

abstract class ActiveRideLocalDataSource {
  Future<void> saveActiveRide(ActiveRide ride);
  Future<ActiveRideSnapshot?> readActiveRide();
  Future<void> clearActiveRide();
}

class ActiveRideLocalDataSourceImpl implements ActiveRideLocalDataSource {
  ActiveRideLocalDataSourceImpl(this._storage);

  final LocalStorageService _storage;

  @override
  Future<void> saveActiveRide(ActiveRide ride) async {
    final ActiveRideSnapshot snapshot = ActiveRideSnapshot.fromRide(ride);
    await _storage.setString(
      StorageKeys.activeRide,
      jsonEncode(snapshot.toJson()),
    );
  }

  @override
  Future<ActiveRideSnapshot?> readActiveRide() async {
    final String? raw = _storage.getString(StorageKeys.activeRide);
    if (raw == null || raw.isEmpty) return null;
    try {
      return ActiveRideSnapshot.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      throw const CacheException('Unable to restore active ride');
    }
  }

  @override
  Future<void> clearActiveRide() async {
    await _storage.remove(StorageKeys.activeRide);
  }
}
