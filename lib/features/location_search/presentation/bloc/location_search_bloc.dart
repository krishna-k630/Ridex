import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../services/location/google_places_service.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../../saved_places/domain/entities/saved_address.dart';
import '../../../saved_places/domain/repositories/saved_places_repository.dart';
import '../../domain/repositories/location_search_repository.dart';

part 'location_search_event.dart';
part 'location_search_state.dart';

class LocationSearchBloc
    extends Bloc<LocationSearchEvent, LocationSearchState> {
  LocationSearchBloc({
    required LocationSearchRepository locationSearchRepository,
    required SavedPlacesRepository savedPlacesRepository,
  })  : _locationSearchRepository = locationSearchRepository,
        _savedPlacesRepository = savedPlacesRepository,
        super(const LocationSearchState()) {
    on<LocationSearchStarted>(_onStarted);
    on<LocationSearchQueryChanged>(_onQueryChanged);
    on<LocationSearchSuggestionSelected>(_onSuggestionSelected);
    on<LocationSearchPlaceSelected>(_onPlaceSelected);
    on<LocationSearchUseCurrentRequested>(_onUseCurrent);
  }

  final LocationSearchRepository _locationSearchRepository;
  final SavedPlacesRepository _savedPlacesRepository;
  int _searchRequestId = 0;

  Future<void> _onStarted(
    LocationSearchStarted event,
    Emitter<LocationSearchState> emit,
  ) async {
    emit(
      state.copyWith(
        mode: event.mode,
        bias: event.bias,
        status: LocationSearchStatus.loading,
        clearSelected: true,
        clearMessage: true,
        query: '',
        suggestions: const [],
      ),
    );
    try {
      final results = await Future.wait([
        _locationSearchRepository.getRecentSearches(),
        _savedPlacesRepository.getSavedAddresses(),
      ]);
      emit(
        state.copyWith(
          status: LocationSearchStatus.ready,
          recentSearches: results[0] as List<PlaceLocation>,
          savedAddresses: results[1] as List<SavedAddress>,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: LocationSearchStatus.failure,
          message: failure.message,
        ),
      );
    }
  }

  Future<void> _onQueryChanged(
    LocationSearchQueryChanged event,
    Emitter<LocationSearchState> emit,
  ) async {
    final int requestId = ++_searchRequestId;
    emit(
      state.copyWith(
        query: event.query,
        status: LocationSearchStatus.loading,
        clearMessage: true,
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (requestId != _searchRequestId) return;

    if (event.query.trim().isEmpty) {
      emit(
        state.copyWith(
          status: LocationSearchStatus.ready,
          suggestions: const [],
        ),
      );
      return;
    }

    try {
      final List<PlaceSuggestion> results =
          await _locationSearchRepository.searchPlaces(
        query: event.query,
        bias: state.bias,
      );
      if (requestId != _searchRequestId) return;
      emit(
        state.copyWith(
          status: LocationSearchStatus.ready,
          suggestions: results,
        ),
      );
    } on Failure catch (failure) {
      if (requestId != _searchRequestId) return;
      emit(
        state.copyWith(
          status: LocationSearchStatus.failure,
          message: failure.message,
          suggestions: const [],
        ),
      );
    }
  }

  Future<void> _onSuggestionSelected(
    LocationSearchSuggestionSelected event,
    Emitter<LocationSearchState> emit,
  ) async {
    emit(state.copyWith(status: LocationSearchStatus.resolving, clearMessage: true));
    try {
      final PlaceLocation place =
          await _locationSearchRepository.resolvePlaceId(event.placeId);
      await _locationSearchRepository.addRecentSearch(place);
      emit(state.copyWith(status: LocationSearchStatus.ready, selected: place));
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: LocationSearchStatus.failure,
          message: failure.message,
        ),
      );
    }
  }

  Future<void> _onPlaceSelected(
    LocationSearchPlaceSelected event,
    Emitter<LocationSearchState> emit,
  ) async {
    await _locationSearchRepository.addRecentSearch(event.place);
    emit(state.copyWith(selected: event.place));
  }

  Future<void> _onUseCurrent(
    LocationSearchUseCurrentRequested event,
    Emitter<LocationSearchState> emit,
  ) async {
    emit(state.copyWith(status: LocationSearchStatus.resolving, clearMessage: true));
    try {
      final PlaceLocation place =
          await _locationSearchRepository.getCurrentPlace();
      emit(state.copyWith(status: LocationSearchStatus.ready, selected: place));
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: LocationSearchStatus.failure,
          message: failure.message,
        ),
      );
    }
  }
}
