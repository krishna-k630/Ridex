import 'dart:convert';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../services/storage/local_storage_service.dart';
import '../models/saved_address_model.dart';

abstract class SavedPlacesLocalDataSource {
  Future<List<SavedAddressModel>> getAddresses();
  Future<void> saveAddresses(List<SavedAddressModel> addresses);
}

class SavedPlacesLocalDataSourceImpl implements SavedPlacesLocalDataSource {
  SavedPlacesLocalDataSourceImpl(this._localStorage);

  final LocalStorageService _localStorage;

  @override
  Future<List<SavedAddressModel>> getAddresses() async {
    final String? raw = _localStorage.getString(StorageKeys.savedAddresses);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => SavedAddressModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      throw const CacheException('Unable to read saved addresses');
    }
  }

  @override
  Future<void> saveAddresses(List<SavedAddressModel> addresses) async {
    final String encoded =
        jsonEncode(addresses.map((e) => e.toJson()).toList());
    await _localStorage.setString(StorageKeys.savedAddresses, encoded);
  }
}
