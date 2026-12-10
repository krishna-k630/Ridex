import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/rx_secondary_button.dart';
import '../../../../shared/widgets/vehicles/vehicle_illustration.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../../../ride_booking/domain/entities/assigned_driver.dart';

class OtpArrivalPanel extends StatelessWidget {
  const OtpArrivalPanel({
    super.key,
    required this.ride,
    required this.driver,
    required this.onSimulateVerify,
    required this.onCall,
    required this.onChat,
    required this.onSafety,
    required this.onCancel,
    this.onLocatePartner,
    this.showDemoActions = true,
  });

  final ActiveRide ride;
  final AssignedDriver driver;
  final VoidCallback onSimulateVerify;
  final VoidCallback onCall;
  final VoidCallback onChat;
  final VoidCallback onSafety;
  final VoidCallback onCancel;
  final VoidCallback? onLocatePartner;
  final bool showDemoActions;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.52,
      minChildSize: 0.36,
      maxChildSize: 0.88,
      builder: (context, controller) {
        return Material(
          color: Theme.of(context).colorScheme.surface,
          elevation: 16,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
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
              const SizedBox(height: 14),
              Text(
                'Your Captain Has Arrived',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                ride.pickup.name,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.secondaryText,
                    ),
              ),
              if (showDemoActions) ...[
                const SizedBox(height: 12),
                const RxDemoBanner(
                  message:
                      'Share this OTP with your captain. Demo verify simulates captain-side confirmation.',
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      driver.photoInitials,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
                          '${driver.vehicleModel} · ${driver.registrationNumber}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  VehicleIllustration(type: driver.vehicleType, size: 48),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Text(
                      'Ride start OTP',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      driver.rideOtp,
                      style:
                          Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 10,
                                color: AppColors.primary,
                              ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: onCall,
                    icon: const Icon(Icons.call_rounded),
                  ),
                  IconButton.filledTonal(
                    onPressed: onChat,
                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                  ),
                  IconButton.filledTonal(
                    onPressed: onSafety,
                    icon: const Icon(Icons.shield_outlined),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: onCancel,
                    child: const Text('Cancel ride'),
                  ),
                ],
              ),
              if (onLocatePartner != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: onLocatePartner,
                    icon: const Icon(Icons.near_me_rounded),
                    label: const Text('Locate partner'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
              if (showDemoActions) ...[
                const SizedBox(height: 8),
                RxPrimaryButton(
                  label: 'Demo: captain verified OTP',
                  onPressed: onSimulateVerify,
                ),
              ],
              const SizedBox(height: 8),
              RxSecondaryButton(
                label: 'Waiting for captain…',
                onPressed: () {},
              ),
            ],
          ),
        );
      },
    );
  }
}
