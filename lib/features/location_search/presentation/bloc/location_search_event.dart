part of 'location_search_bloc.dart';

enum LocationSelectionMode { pickup, destination, stop, savedPlace }

sealed class LocationSearchEvent extends Equatable {
  const LocationSearchEvent();

  @override
  List<Object?> get props => [];
}

class LocationSearchStarted extends LocationSearchEvent {
  const LocationSearchStarted({
    required this.mode,
    this.bias,
  });

  final LocationSelectionMode mode;
  final LatLng? bias;

  @override
  List<Object?> get props => [mode, bias];
}

class LocationSearchQueryChanged extends LocationSearchEvent {
  const LocationSearchQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class LocationSearchSuggestionSelected extends LocationSearchEvent {
  const LocationSearchSuggestionSelected(this.placeId);

  final String placeId;

  @override
  List<Object?> get props => [placeId];
}

class LocationSearchPlaceSelected extends LocationSearchEvent {
  const LocationSearchPlaceSelected(this.place);

  final PlaceLocation place;

  @override
  List<Object?> get props => [place];
}

class LocationSearchUseCurrentRequested extends LocationSearchEvent {
  const LocationSearchUseCurrentRequested();
}
