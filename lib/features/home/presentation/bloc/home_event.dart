part of 'home_bloc.dart';

sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class HomeStarted extends HomeEvent {
  const HomeStarted();
}

class HomeRefreshed extends HomeEvent {
  const HomeRefreshed();
}

class HomeCategorySelected extends HomeEvent {
  const HomeCategorySelected(this.categoryId);

  final String categoryId;

  @override
  List<Object?> get props => [categoryId];
}

class HomePickupUpdated extends HomeEvent {
  const HomePickupUpdated(this.place);

  final PlaceLocation place;

  @override
  List<Object?> get props => [place];
}

class HomeDestinationUpdated extends HomeEvent {
  const HomeDestinationUpdated(this.place);

  final PlaceLocation place;

  @override
  List<Object?> get props => [place];
}

class HomeStopAdded extends HomeEvent {
  const HomeStopAdded(this.place);

  final PlaceLocation place;

  @override
  List<Object?> get props => [place];
}

class HomeStopRemoved extends HomeEvent {
  const HomeStopRemoved(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

class HomeLocationsSwapped extends HomeEvent {
  const HomeLocationsSwapped();
}

class HomeCameraMoved extends HomeEvent {
  const HomeCameraMoved(this.camera);

  final MapCamera camera;

  @override
  List<Object?> get props => [camera];
}

class HomeRecenterRequested extends HomeEvent {
  const HomeRecenterRequested();
}

class HomeOfferTapped extends HomeEvent {
  const HomeOfferTapped(this.offer);

  final PromoOffer offer;

  @override
  List<Object?> get props => [offer];
}

class HomeClearTripSelection extends HomeEvent {
  const HomeClearTripSelection();
}

class HomeOpenLocationSettingsRequested extends HomeEvent {
  const HomeOpenLocationSettingsRequested();
}
