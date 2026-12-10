import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/saved_address.dart';
import '../../domain/repositories/saved_places_repository.dart';

enum SavedPlacesStatus { initial, loading, ready, failure }

class SavedPlacesState extends Equatable {
  const SavedPlacesState({
    this.status = SavedPlacesStatus.initial,
    this.addresses = const [],
    this.message,
  });

  final SavedPlacesStatus status;
  final List<SavedAddress> addresses;
  final String? message;

  SavedPlacesState copyWith({
    SavedPlacesStatus? status,
    List<SavedAddress>? addresses,
    String? message,
    bool clearMessage = false,
  }) {
    return SavedPlacesState(
      status: status ?? this.status,
      addresses: addresses ?? this.addresses,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [status, addresses, message];
}

class SavedPlacesCubit extends Cubit<SavedPlacesState> {
  SavedPlacesCubit(this._repository) : super(const SavedPlacesState());

  final SavedPlacesRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(status: SavedPlacesStatus.loading, clearMessage: true));
    try {
      final List<SavedAddress> addresses = await _repository.getSavedAddresses();
      emit(
        state.copyWith(
          status: SavedPlacesStatus.ready,
          addresses: addresses,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: SavedPlacesStatus.failure,
          message: failure.message,
        ),
      );
    }
  }

  Future<void> add(SavedAddress address) async {
    try {
      await _repository.addAddress(address);
      await load();
      emit(state.copyWith(message: 'Address saved'));
    } on Failure catch (failure) {
      emit(state.copyWith(message: failure.message));
    }
  }

  Future<void> update(SavedAddress address) async {
    try {
      await _repository.updateAddress(address);
      await load();
      emit(state.copyWith(message: 'Address updated'));
    } on Failure catch (failure) {
      emit(state.copyWith(message: failure.message));
    }
  }

  Future<void> delete(String id) async {
    try {
      await _repository.deleteAddress(id);
      await load();
      emit(state.copyWith(message: 'Address deleted'));
    } on Failure catch (failure) {
      emit(state.copyWith(message: failure.message));
    }
  }
}
