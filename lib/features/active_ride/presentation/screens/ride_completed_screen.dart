import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/rx_secondary_button.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../bloc/ride_bloc.dart';

class RideCompletedScreen extends StatelessWidget {
  const RideCompletedScreen({super.key, this.ride});

  final ActiveRide? ride;

  @override
  Widget build(BuildContext context) {
    final ActiveRide? r = ride;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              const Icon(
                Icons.check_circle_rounded,
                size: 72,
                color: AppColors.success,
              ),
              const SizedBox(height: 16),
              Text(
                'Ride completed',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                r == null
                    ? 'Thanks for riding with RideX'
                    : '${r.pickup.name} → ${r.destination.name}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.secondaryText,
                    ),
              ),
              const SizedBox(height: 20),
              const RxDemoBanner(
                message:
                    'Payment and rating arrive in Phase 5. Fare shown is the booking estimate.',
              ),
              const SizedBox(height: 20),
              if (r != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _row(
                        context,
                        'Distance',
                        '${(r.fare.distanceMeters / 1000).toStringAsFixed(1)} km',
                      ),
                      _row(
                        context,
                        'Duration',
                        '${(r.fare.durationSeconds / 60).round()} min (est.)',
                      ),
                      _row(
                        context,
                        'Estimated fare',
                        '₹${r.fare.totalInr}',
                      ),
                      _row(
                        context,
                        'Payment',
                        r.paymentMethod.name.toUpperCase(),
                      ),
                    ],
                  ),
                ),
              const Spacer(),
              RxPrimaryButton(
                label: 'Continue to home',
                onPressed: () {
                  sl<RideBloc>().add(const RideClearSession());
                  context.go(RoutePaths.home);
                },
              ),
              const SizedBox(height: 10),
              RxSecondaryButton(
                label: 'Rate & pay (Phase 5)',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Payment and rating UI is planned for Phase 5.',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
