import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/fare_estimate.dart';

class VehicleSelectionState extends Equatable {
  const VehicleSelectionState({this.selectedVehicleId, this.selectedFare});

  final String? selectedVehicleId;
  final FareEstimate? selectedFare;

  VehicleSelectionState copyWith({
    String? selectedVehicleId,
    FareEstimate? selectedFare,
  }) {
    return VehicleSelectionState(
      selectedVehicleId: selectedVehicleId ?? this.selectedVehicleId,
      selectedFare: selectedFare ?? this.selectedFare,
    );
  }

  @override
  List<Object?> get props => [selectedVehicleId, selectedFare];
}

class VehicleSelectionCubit extends Cubit<VehicleSelectionState> {
  VehicleSelectionCubit() : super(const VehicleSelectionState());

  void select(FareEstimate estimate) {
    emit(
      VehicleSelectionState(
        selectedVehicleId: estimate.vehicle.id,
        selectedFare: estimate,
      ),
    );
  }

  void clear() => emit(const VehicleSelectionState());
}
