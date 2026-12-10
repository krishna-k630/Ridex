import 'dart:async';
import 'dart:math';

import '../../../../shared/models/lat_lng.dart';
import '../../../home/domain/entities/vehicle_category.dart';
import '../../domain/entities/assigned_driver.dart';
import '../../domain/services/ride_matching_service.dart';

/// Demo-only captain matching. Labels outcomes as simulated — not live supply.
class MockRideMatchingService implements RideMatchingService {
  MockRideMatchingService({Random? random}) : _random = random ?? Random();

  final Random _random;
  Completer<void>? _cancelToken;

  static const List<_DemoCaptain> _captains = [
    _DemoCaptain('Arjun Rao', 'AR', 4.86, 1240, 'Honda Activa 6G', 'TS09 AB 2145'),
    _DemoCaptain('Sneha Reddy', 'SR', 4.92, 980, 'Bajaj RE Auto', 'TS07 CD 8831'),
    _DemoCaptain('Vikram Shah', 'VS', 4.78, 2104, 'Swift Dzire', 'TS10 EF 4520'),
    _DemoCaptain('Meera Iyer', 'MI', 4.95, 1566, 'Hyundai Aura', 'TS08 GH 1190'),
    _DemoCaptain('Rahul Khan', 'RK', 4.71, 870, 'Toyota Innova', 'TS09 IJ 6672'),
  ];

  @override
  Future<RideMatchResult> findDriver({
    required VehicleCategory vehicle,
    required LatLng pickup,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    _cancelToken = Completer<void>();
    final Completer<void> cancel = _cancelToken!;

    try {
      // Simulated search delay (demo).
      final int waitMs = 2800 + _random.nextInt(3200);
      final bool cancelledEarly = await Future.any<bool>([
        Future<bool>.delayed(Duration(milliseconds: waitMs), () => false),
        cancel.future.then((_) => true),
        Future<bool>.delayed(timeout, () => false),
      ]);

      if (cancelledEarly || cancel.isCompleted) {
        return const RideMatchResult.timedOut('Search cancelled.');
      }

      // ~12% chance of timeout / no drivers for demo retry UX.
      final int roll = _random.nextInt(100);
      if (roll < 8) {
        return const RideMatchResult.noDrivers(
          'Demo: no simulated captains nearby. Try again.',
        );
      }
      if (roll < 14) {
        return const RideMatchResult.timedOut(
          'Demo: matching timed out. You can retry.',
        );
      }

      final _DemoCaptain captain =
          _captains[_random.nextInt(_captains.length)];
      final String otp =
          (1000 + _random.nextInt(9000)).toString().padLeft(4, '0');
      final LatLng driverPoint = LatLng(
        pickup.latitude + (_random.nextDouble() - 0.5) * 0.008,
        pickup.longitude + (_random.nextDouble() - 0.5) * 0.008,
      );

      return RideMatchResult.assigned(
        AssignedDriver(
          id: 'demo_driver_${DateTime.now().millisecondsSinceEpoch}',
          name: captain.name,
          rating: captain.rating,
          tripsCompleted: captain.trips,
          vehicleModel: captain.vehicleModel,
          registrationNumber: captain.registration,
          vehicleType: vehicle.type,
          etaMinutes: vehicle.etaMinutes,
          phoneMasked: '+91 ••••••${1000 + _random.nextInt(9000)}',
          photoInitials: captain.initials,
          rideOtp: otp,
          coordinates: driverPoint,
        ),
      );
    } finally {
      _cancelToken = null;
    }
  }

  @override
  Future<void> cancelSearch() async {
    final Completer<void>? token = _cancelToken;
    if (token != null && !token.isCompleted) {
      token.complete();
    }
  }
}

class _DemoCaptain {
  const _DemoCaptain(
    this.name,
    this.initials,
    this.rating,
    this.trips,
    this.vehicleModel,
    this.registration,
  );

  final String name;
  final String initials;
  final double rating;
  final int trips;
  final String vehicleModel;
  final String registration;
}
