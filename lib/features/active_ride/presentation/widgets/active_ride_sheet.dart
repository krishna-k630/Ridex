import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../../shared/widgets/rx_secondary_button.dart';
import '../../../../shared/widgets/vehicles/vehicle_illustration.dart';
import '../../../ride_booking/domain/entities/assigned_driver.dart';
import '../bloc/ride_bloc.dart';

class ActiveRideSheet extends StatelessWidget {
  const ActiveRideSheet({
    super.key,
    required this.state,
    required this.inTrip,
    this.onCall,
    this.onChat,
    this.onSafety,
    this.onCancel,
    this.onShare,
    this.onSimulateVerify,
    required this.scrollController,
    required this.expanded,
  });

  final RideState state;
  final bool inTrip;
  final VoidCallback? onCall;
  final VoidCallback? onChat;
  final VoidCallback? onSafety;
  final VoidCallback? onCancel;
  final VoidCallback? onShare;
  final VoidCallback? onSimulateVerify;
  final ScrollController scrollController;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final AssignedDriver? driver = state.ride?.driver;
    final pose = state.driverPose;

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
          color: isDark ? AppColors.darkSurface : Colors.white,
          elevation: 8,
          shadowColor: Colors.black26,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (state.isDemoTracking)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: RxDemoBanner(
                    message:
                        'Simulated captain movement on Google Maps road polyline.',
                  ),
                ),
              if (driver != null)
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.primaryLight,
                      child: Text(
                        driver.photoInitials,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            driver.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '★ ${driver.rating.toStringAsFixed(2)} · ${driver.vehicleModel}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (!inTrip)
                            Text(
                              'OTP ${driver.rideOtp}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                        ],
                      ),
                    ),
                    VehicleIllustration(type: driver.vehicleType, size: 52),
                  ],
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (onCall != null)
                    IconButton.filledTonal(
                      onPressed: onCall,
                      icon: const Icon(Icons.call_rounded),
                    ),
                  if (onChat != null)
                    IconButton.filledTonal(
                      onPressed: onChat,
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                    ),
                  if (onSafety != null)
                    IconButton.filledTonal(
                      onPressed: onSafety,
                      icon: const Icon(Icons.shield_outlined),
                    ),
                  const Spacer(),
                  if (!inTrip && onCancel != null)
                    TextButton(
                      onPressed: onCancel,
                      child: const Text('Cancel'),
                    ),
                ],
              ),
              if (expanded) ...[
                const SizedBox(height: 16),
                _row(context, 'Vehicle no.', driver?.registrationNumber ?? '—'),
                _row(
                  context,
                  'Pickup',
                  state.ride?.pickup.name ?? '—',
                ),
                _row(
                  context,
                  'Destination',
                  state.ride?.destination.name ?? '—',
                ),
                _row(
                  context,
                  'Distance',
                  pose?.remainingLabel ?? state.routeDistanceLabel ?? '—',
                ),
                _row(
                  context,
                  'Trip time',
                  state.routeDurationLabel ?? state.rideDurationLabel ?? '—',
                ),
                if (onShare != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: onShare,
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text('Share ride'),
                    ),
                  ),
                if (onSimulateVerify != null)
                  RxSecondaryButton(
                    label: 'Demo: captain verified OTP',
                    onPressed: onSimulateVerify!,
                  ),
              ],
              if (inTrip && expanded) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _progress(pose?.remainingMeters),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                  color: AppColors.primary,
                  backgroundColor: AppColors.primaryLight,
                ),
                const SizedBox(height: 6),
                Text(
                  'Ride progress (demo estimate)',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.secondaryText,
                      ),
                ),
              ],
            ],
          ),
        );
  }

  double _progress(int? remaining) {
    if (remaining == null) return 0.15;
    final double p = 1 - (remaining / 8000);
    return p.clamp(0.08, 0.95);
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.secondaryText,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
