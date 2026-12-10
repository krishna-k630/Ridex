import '../../../../shared/models/place_location.dart';
import '../../../location_search/domain/repositories/location_search_repository.dart';
import '../../../ride_booking/data/datasources/fare_pricing_mock_datasource.dart';
import '../../domain/entities/promo_offer.dart';
import '../../domain/entities/vehicle_category.dart';
import '../../domain/repositories/home_repository.dart';

class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(this._locationSearchRepository);

  final LocationSearchRepository _locationSearchRepository;

  @override
  Future<List<VehicleCategory>> getVehicleCategories() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return FarePricingMockDataSource.pricing.map((e) => e.vehicle).toList();
  }

  @override
  Future<List<PromoOffer>> getOffers() async {
    return AppVehicleCatalog.offers;
  }

  @override
  Future<List<PlaceLocation>> getRecentDestinations() {
    return _locationSearchRepository.getRecentDestinations();
  }
}

/// Non-location catalog data (offers). Vehicle pricing lives in fare mock DS.
abstract final class AppVehicleCatalog {
  static List<VehicleCategory> get categories =>
      FarePricingMockDataSource.pricing.map((e) => e.vehicle).toList();

  static const List<PromoOffer> offers = [
    PromoOffer(
      id: 'offer_first',
      title: 'First ride free up to ₹50',
      subtitle: 'Use code RIDEX50 on your next booking',
      code: 'RIDEX50',
      accentColorValue: 0xFF5B4BFF,
    ),
    PromoOffer(
      id: 'offer_bike',
      title: 'Flat ₹20 off on Bike',
      subtitle: 'Valid on trips under 8 km',
      code: 'BIKE20',
      accentColorValue: 0xFFFFB020,
    ),
  ];
}
