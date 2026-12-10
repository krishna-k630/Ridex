import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../services/location/geolocation_service.dart';
import '../../../../services/location/google_places_service.dart';
import '../../../../services/location/reverse_geocoding_service.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../domain/repositories/location_search_repository.dart';
import '../datasources/location_search_local_datasource.dart';

class LocationSearchRepositoryImpl implements LocationSearchRepository {
  LocationSearchRepositoryImpl({
    required LocationSearchLocalDataSource localDataSource,
    required GooglePlacesService placesService,
    required GeolocationService geolocationService,
    required ReverseGeocodingService reverseGeocodingService,
  })  : _local = localDataSource,
        _places = placesService,
        _geo = geolocationService,
        _reverse = reverseGeocodingService;

  final LocationSearchLocalDataSource _local;
  final GooglePlacesService _places;
  final GeolocationService _geo;
  final ReverseGeocodingService _reverse;

  @override
  Future<List<PlaceSuggestion>> searchPlaces({
    required String query,
    LatLng? bias,
  }) async {
    try {
      return await _places.autocomplete(query: query, bias: bias);
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    }
  }

  @override
  Future<PlaceLocation> resolvePlaceId(String placeId) async {
    try {
      return await _places.fetchPlaceDetails(placeId);
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    }
  }

  @override
  Future<PlaceLocation> reverseGeocode(LatLng point) async {
    try {
      return await _reverse.fromCoordinates(point);
    } on Failure {
      rethrow;
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<PlaceLocation> getCurrentPlace() async {
    try {
      final LatLng point = await _geo.getCurrentCoordinates();
      return await _reverse.fromCoordinates(point);
    } on Failure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (error) {
      throw PermissionFailure(
        'Unable to get current location. ${error.toString()}',
      );
    }
  }

  @override
  Future<List<PlaceLocation>> getRecentSearches() async {
    try {
      return await _local.getRecentSearches();
    } on CacheException catch (e) {
      throw CacheFailure(e.message);
    }
  }

  @override
  Future<void> addRecentSearch(PlaceLocation place) async {
    try {
      await _local.addRecentSearch(place);
    } on CacheException catch (e) {
      throw CacheFailure(e.message);
    }
  }

  @override
  Future<List<PlaceLocation>> getRecentDestinations() async {
    try {
      return await _local.getRecentDestinations();
    } on CacheException catch (e) {
      throw CacheFailure(e.message);
    }
  }

  @override
  Future<void> addRecentDestination(PlaceLocation place) async {
    try {
      await _local.addRecentDestination(place);
    } on CacheException catch (e) {
      throw CacheFailure(e.message);
    }
  }
}
