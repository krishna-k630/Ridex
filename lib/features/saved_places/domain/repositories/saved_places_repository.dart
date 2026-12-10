import '../entities/saved_address.dart';

abstract class SavedPlacesRepository {
  Future<List<SavedAddress>> getSavedAddresses();
  Future<SavedAddress> addAddress(SavedAddress address);
  Future<SavedAddress> updateAddress(SavedAddress address);
  Future<void> deleteAddress(String id);
  Future<SavedAddress?> getByType(SavedAddressType type);
}
