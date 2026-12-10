import '../../../../shared/models/place_location.dart';
import '../entities/promo_offer.dart';
import '../entities/vehicle_category.dart';

abstract class HomeRepository {
  Future<List<VehicleCategory>> getVehicleCategories();
  Future<List<PromoOffer>> getOffers();
  Future<List<PlaceLocation>> getRecentDestinations();
}
