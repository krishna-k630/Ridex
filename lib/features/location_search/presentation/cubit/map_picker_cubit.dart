import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/map_camera.dart';
import '../../../../shared/models/place_location.dart';
import '../../domain/repositories/location_search_repository.dart';

enum MapPickerStatus { initial, ready, resolving, failure }

class MapPickerState extends Equatable {
  const MapPickerState({
    this.status = MapPickerStatus.initial,
    this.camera = const MapCamera(center: LatLng(20.5937, 78.9629), zoom: 5),
    this.center,
    this.resolved,
    this.message,
  });

  final MapPickerStatus status;
  final MapCamera camera;
  final LatLng? center;
  final PlaceLocation? resolved;
  final String? message;

  MapPickerState copyWith({
    MapPickerStatus? status,
    MapCamera? camera,
    LatLng? center,
    PlaceLocation? resolved,
    String? message,
    bool clearResolved = false,
    bool clearMessage = false,
  }) {
    return MapPickerState(
      status: status ?? this.status,
      camera: camera ?? this.camera,
      center: center ?? this.center,
      resolved: clearResolved ? null : (resolved ?? this.resolved),
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [status, camera, center, resolved, message];
}

class MapPickerCubit extends Cubit<MapPickerState> {
  MapPickerCubit(this._repository) : super(const MapPickerState());

  final LocationSearchRepository _repository;
  int _resolveRequestId = 0;

  Future<void> start({LatLng? initial}) async {
    emit(state.copyWith(status: MapPickerStatus.resolving, clearMessage: true));
    try {
      final LatLng point = initial ??
          (await _repository.getCurrentPlace()).coordinates;
      emit(
        state.copyWith(
          status: MapPickerStatus.ready,
          center: point,
          camera: MapCamera(center: point, zoom: 16),
        ),
      );
      await resolveCenter(point);
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: MapPickerStatus.failure,
          message: failure.message,
        ),
      );
    }
  }

  void onCameraMoved(MapCamera camera) {
    emit(
      state.copyWith(
        camera: camera,
        center: camera.center,
        status: MapPickerStatus.resolving,
        clearResolved: true,
      ),
    );
  }

  Future<void> onCameraIdle() async {
    final LatLng? center = state.center;
    if (center == null) return;
    await resolveCenter(center);
  }

  Future<void> resolveCenter(LatLng point) async {
    final int requestId = ++_resolveRequestId;
    emit(
      state.copyWith(
        status: MapPickerStatus.resolving,
        center: point,
        clearMessage: true,
      ),
    );
    try {
      final PlaceLocation place = await _repository.reverseGeocode(point);
      if (requestId != _resolveRequestId) return;
      emit(
        state.copyWith(
          status: MapPickerStatus.ready,
          resolved: place.copyWith(coordinates: point),
        ),
      );
    } on Failure catch (failure) {
      if (requestId != _resolveRequestId) return;
      emit(
        state.copyWith(
          status: MapPickerStatus.failure,
          message: failure.message,
        ),
      );
    }
  }
}
