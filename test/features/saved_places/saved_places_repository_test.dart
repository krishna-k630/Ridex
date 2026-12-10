import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/features/saved_places/data/datasources/saved_places_local_datasource.dart';
import 'package:ridex_customer/features/saved_places/data/models/saved_address_model.dart';
import 'package:ridex_customer/features/saved_places/data/repositories/saved_places_repository_impl.dart';
import 'package:ridex_customer/features/saved_places/domain/entities/saved_address.dart';
import 'package:ridex_customer/services/storage/local_storage_service.dart';
import 'package:ridex_customer/shared/models/lat_lng.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SavedPlacesRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    repository = SavedPlacesRepositoryImpl(
      SavedPlacesLocalDataSourceImpl(LocalStorageService(prefs)),
    );
  });

  test('starts empty with no hardcoded addresses', () async {
    final List<SavedAddress> addresses = await repository.getSavedAddresses();
    expect(addresses, isEmpty);
  });

  test('adds and deletes an other address with coordinates', () async {
    await repository.addAddress(
      const SavedAddressModel(
        id: 'gym',
        label: 'Gym',
        address: 'Sample Road',
        coordinates: LatLng(17.4483, 78.3915),
        type: SavedAddressType.other,
        placeId: 'place_gym',
      ),
    );

    List<SavedAddress> addresses = await repository.getSavedAddresses();
    expect(addresses.any((e) => e.id == 'gym'), isTrue);
    expect(addresses.first.placeId, 'place_gym');

    await repository.deleteAddress('gym');
    addresses = await repository.getSavedAddresses();
    expect(addresses.any((e) => e.id == 'gym'), isFalse);
  });
}
