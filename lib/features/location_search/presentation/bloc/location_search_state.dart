part of 'location_search_bloc.dart';

enum LocationSearchStatus { initial, loading, ready, resolving, failure }

class LocationSearchState extends Equatable {
  const LocationSearchState({
    this.status = LocationSearchStatus.initial,
    this.mode = LocationSelectionMode.destination,
    this.query = '',
    this.suggestions = const [],
    this.recentSearches = const [],
    this.savedAddresses = const [],
    this.bias,
    this.selected,
    this.message,
  });

  final LocationSearchStatus status;
  final LocationSelectionMode mode;
  final String query;
  final List<PlaceSuggestion> suggestions;
  final List<PlaceLocation> recentSearches;
  final List<SavedAddress> savedAddresses;
  final LatLng? bias;
  final PlaceLocation? selected;
  final String? message;

  LocationSearchState copyWith({
    LocationSearchStatus? status,
    LocationSelectionMode? mode,
    String? query,
    List<PlaceSuggestion>? suggestions,
    List<PlaceLocation>? recentSearches,
    List<SavedAddress>? savedAddresses,
    LatLng? bias,
    PlaceLocation? selected,
    String? message,
    bool clearSelected = false,
    bool clearMessage = false,
    bool clearBias = false,
  }) {
    return LocationSearchState(
      status: status ?? this.status,
      mode: mode ?? this.mode,
      query: query ?? this.query,
      suggestions: suggestions ?? this.suggestions,
      recentSearches: recentSearches ?? this.recentSearches,
      savedAddresses: savedAddresses ?? this.savedAddresses,
      bias: clearBias ? null : (bias ?? this.bias),
      selected: clearSelected ? null : (selected ?? this.selected),
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [
        status,
        mode,
        query,
        suggestions,
        recentSearches,
        savedAddresses,
        bias,
        selected,
        message,
      ];
}
