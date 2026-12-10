import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/vehicles/vehicle_illustration.dart';
import '../../domain/entities/fare_estimate.dart';
import '../../domain/entities/payment_method.dart';
import '../bloc/ride_booking_bloc.dart';

Future<void> showBookingConfirmationSheet({
  required BuildContext context,
  required RideBookingState booking,
  required VoidCallback onConfirm,
  required VoidCallback onChangePayment,
  required VoidCallback onApplyCoupon,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      final FareEstimate fare = booking.selectedFare!;
      final PaymentMethod payment = booking.paymentMethod;
      final FareBreakdown b = fare.breakdown;

      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Material(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  const SizedBox(height: 16),
                  Text(
                    'Confirm your ride',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Estimated demo fare · simulated captain matching next',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.secondaryText,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      VehicleIllustration(type: fare.vehicle.type, size: 56),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fare.vehicle.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${booking.distanceLabel} · ${booking.durationLabel}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${AppConstants.currencySymbol}${fare.totalInr}',
                        style:
                            Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _AddressRow(
                    label: 'Pickup',
                    value: booking.pickup?.name ?? '—',
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 8),
                  _AddressRow(
                    label: 'Drop',
                    value: booking.destination?.name ?? '—',
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 14),
                  _BreakdownTile(
                    title: 'Fare breakdown (demo)',
                    rows: [
                      ('Base fare', b.baseFareInr),
                      ('Distance', b.distanceChargeInr),
                      ('Time', b.timeChargeInr),
                      ('Booking fee', b.bookingFeeInr),
                      if (b.discountInr > 0) ('Discount', -b.discountInr),
                      ('Taxes (demo)', b.taxesInr),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.payments_outlined,
                        color: AppColors.primary),
                    title: Text(payment.label),
                    subtitle: Text(payment.subtitle),
                    trailing: TextButton(
                      onPressed: onChangePayment,
                      child: const Text('Change'),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.local_offer_outlined,
                        color: AppColors.secondary),
                    title: Text(
                      booking.couponCode?.isNotEmpty == true
                          ? 'Coupon ${booking.couponCode}'
                          : 'Apply coupon',
                    ),
                    subtitle: const Text('Demo discounts only'),
                    trailing: TextButton(
                      onPressed: onApplyCoupon,
                      child: Text(
                        booking.couponCode?.isNotEmpty == true
                            ? 'Edit'
                            : 'Apply',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  RxPrimaryButton(
                    label: 'Confirm Ride',
                    isLoading: booking.confirming,
                    enabled: !booking.confirming,
                    icon: Icons.check_rounded,
                    onPressed: () {
                      Navigator.of(context).pop();
                      onConfirm();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _AddressRow extends StatelessWidget {
  const _AddressRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.secondaryText,
                    ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BreakdownTile extends StatelessWidget {
  const _BreakdownTile({required this.title, required this.rows});

  final String title;
  final List<(String, int)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ...rows.map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(child: Text(row.$1)),
                  Text(
                    '${row.$2 < 0 ? '-' : ''}${AppConstants.currencySymbol}${row.$2.abs()}',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
