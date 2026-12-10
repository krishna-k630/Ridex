import 'package:equatable/equatable.dart';

enum VehicleType { bike, auto, miniCab, sedan, suv }

class VehicleCategory extends Equatable {
  const VehicleCategory({
    required this.id,
    required this.name,
    required this.description,
    required this.etaMinutes,
    required this.capacity,
    required this.startingFareInr,
    required this.type,
    this.isRecommended = false,
  });

  final String id;
  final String name;
  final String description;
  final int etaMinutes;
  final int capacity;
  final int startingFareInr;
  final VehicleType type;
  final bool isRecommended;

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        etaMinutes,
        capacity,
        startingFareInr,
        type,
        isRecommended,
      ];
}
