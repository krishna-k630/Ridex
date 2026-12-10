import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/saved_address.dart';
import '../../domain/repositories/saved_places_repository.dart';
import '../datasources/saved_places_local_datasource.dart';
import '../models/saved_address_model.dart';

class SavedPlacesRepositoryImpl implements SavedPlacesRepository {
  SavedPlacesRepositoryImpl(this._local);

  final SavedPlacesLocalDataSource _local;

  @override
  Future<List<SavedAddress>> getSavedAddresses() async {
    try {
      return await _local.getAddresses();
    } on CacheException catch (e) {
      throw CacheFailure(e.message);
    }
  }

  @override
  Future<SavedAddress> addAddress(SavedAddress address) async {
    try {
      final List<SavedAddressModel> current = await _local.getAddresses();
      if (address.type == SavedAddressType.home ||
          address.type == SavedAddressType.work) {
        current.removeWhere((e) => e.type == address.type);
      }
      final SavedAddressModel model = SavedAddressModel.fromEntity(address);
      current.add(model);
      await _local.saveAddresses(current);
      return model;
    } on CacheException catch (e) {
      throw CacheFailure(e.message);
    }
  }

  @override
  Future<SavedAddress> updateAddress(SavedAddress address) async {
    try {
      final List<SavedAddressModel> current = await _local.getAddresses();
      final int index = current.indexWhere((e) => e.id == address.id);
      if (index < 0) {
        throw const CacheFailure('Address not found');
      }
      if (address.type == SavedAddressType.home ||
          address.type == SavedAddressType.work) {
        current.removeWhere(
          (e) => e.type == address.type && e.id != address.id,
        );
      }
      current[index] = SavedAddressModel.fromEntity(address);
      await _local.saveAddresses(current);
      return current[index];
    } on CacheException catch (e) {
      throw CacheFailure(e.message);
    }
  }

  @override
  Future<void> deleteAddress(String id) async {
    try {
      final List<SavedAddressModel> current = await _local.getAddresses();
      current.removeWhere((e) => e.id == id);
      await _local.saveAddresses(current);
    } on CacheException catch (e) {
      throw CacheFailure(e.message);
    }
  }

  @override
  Future<SavedAddress?> getByType(SavedAddressType type) async {
    final List<SavedAddress> all = await getSavedAddresses();
    try {
      return all.firstWhere((e) => e.type == type);
    } catch (_) {
      return null;
    }
  }
}
