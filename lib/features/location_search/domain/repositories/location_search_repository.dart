import '../../../../services/location/google_places_service.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';

abstract class LocationSearchRepository {
  Future<List<PlaceSuggestion>> searchPlaces({
    required String query,
    LatLng? bias,
  });

  Future<PlaceLocation> resolvePlaceId(String placeId);

  Future<PlaceLocation> reverseGeocode(LatLng point);

  Future<PlaceLocation> getCurrentPlace();

  Future<List<PlaceLocation>> getRecentSearches();

  Future<void> addRecentSearch(PlaceLocation place);

  Future<List<PlaceLocation>> getRecentDestinations();

  Future<void> addRecentDestination(PlaceLocation place);
}
