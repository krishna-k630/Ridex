import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../shared/widgets/map/ridex_map_view.dart';
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../../shared/widgets/rx_error_state.dart';
import '../../../../shared/widgets/rx_loading_indicator.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/rx_secondary_button.dart';
import '../../../../shared/widgets/vehicles/vehicle_illustration.dart';
import '../../domain/entities/active_ride.dart';
import '../../domain/entities/cancellation_reason.dart';
import '../../domain/entities/fare_estimate.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/ride_booking_args.dart';
import '../../domain/entities/ride_lifecycle.dart';
import '../bloc/ride_booking_bloc.dart';
import '../widgets/booking_confirmation_sheet.dart';
import '../widgets/booking_vehicle_card.dart';
import '../widgets/cancellation_reason_sheet.dart';
import '../widgets/payment_method_sheet.dart';
import '../widgets/searching_radar.dart';

class RideBookingScreen extends StatelessWidget {
  const RideBookingScreen({super.key, required this.args});

  final RideBookingArgs args;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<RideBookingBloc>()..add(RideBookingStarted(args)),
      child: const _RideBookingView(),
    );
  }
}

class _RideBookingView extends StatelessWidget {
  const _RideBookingView();

  Future<void> _openConfirm(BuildContext context) async {
    final RideBookingBloc bloc = context.read<RideBookingBloc>();
    final RideBookingState state = bloc.state;
    if (state.selectedFare == null) return;

    await showBookingConfirmationSheet(
      context: context,
      booking: state,
      onConfirm: () => bloc.add(const RideBookingConfirmRequested()),
      onChangePayment: () async {
        Navigator.of(context).pop();
        final PaymentMethod? method = await showPaymentMethodSheet(
          context: context,
          selected: state.paymentMethod,
        );
        if (method != null) {
          bloc.add(RideBookingPaymentSelected(method));
        }
        if (context.mounted) await _openConfirm(context);
      },
      onApplyCoupon: () async {
        Navigator.of(context).pop();
        final String? code = await _promptCoupon(context, state.couponCode);
        if (code != null) {
          bloc.add(RideBookingCouponApplied(code));
        }
        if (context.mounted) {
          await Future<void>.delayed(const Duration(milliseconds: 350));
          if (context.mounted) await _openConfirm(context);
        }
      },
    );
  }

  Future<String?> _promptCoupon(BuildContext context, String? current) {
    final TextEditingController controller =
        TextEditingController(text: current ?? '');
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Apply coupon'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'RIDEX50 / BIKE20 / SAVE30',
            helperText: 'Demo coupons only — not billed',
          ),
          textCapitalization: TextCapitalization.characters,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  Future<void> _cancel(BuildContext context) async {
    final CancellationReason? reason = await showCancellationReasonSheet(context);
    if (reason == null || !context.mounted) return;
    context.read<RideBookingBloc>().add(RideBookingCancelRideRequested(reason));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RideBookingBloc, RideBookingState>(
      listenWhen: (p, c) =>
          p.status != c.status ||
          (p.message != c.message && c.message != null),
      listener: (context, state) {
        if (state.status == RideLifecycleStatus.driverAssigned &&
            state.activeRide != null &&
            state.driver != null) {
          final ActiveRide ride = state.activeRide!.copyWith(
            status: RideLifecycleStatus.driverAssigned,
            driver: state.driver,
          );
          context.go(RoutePaths.activeRide, extra: ride);
          return;
        }
        if (state.message != null &&
            state.status != RideLifecycleStatus.rideCancelled) {
          SnackbarUtils.show(context, message: state.message!);
        }
        if (state.status == RideLifecycleStatus.rideCancelled) {
          context.go(RoutePaths.home);
        }
      },
      builder: (context, state) {
        if (state.status == RideLifecycleStatus.idle ||
            state.status == RideLifecycleStatus.fareLoading) {
          return const Scaffold(
            body: RxLoadingIndicator(message: 'Calculating demo fares…'),
          );
        }

        if (state.status == RideLifecycleStatus.error) {
          return Scaffold(
            appBar: AppBar(title: const Text('Book ride')),
            body: RxErrorState(
              message: state.message ?? 'Unable to start booking',
              onRetry: () => context.pop(),
              secondaryLabel: 'Back to Home',
              onSecondary: () => context.go(RoutePaths.home),
            ),
          );
        }

        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: RidexMapView(
                  camera: state.camera,
                  pickup: state.pickup,
                  destination: state.destination,
                  stops: state.stops,
                  route: state.routePoints,
                  fitRoute: state.routePoints.length >= 2 &&
                      state.status != RideLifecycleStatus.driverAssigned,
                  showRecenterButton: false,
                  myLocationEnabled: true,
                  onCameraChanged: (camera) => context
                      .read<RideBookingBloc>()
                      .add(RideBookingCameraMoved(camera)),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Material(
                        color: Theme.of(context).colorScheme.surface,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          onPressed: () {
                            if (state.status ==
                                    RideLifecycleStatus.searchingDriver ||
                                state.status ==
                                    RideLifecycleStatus.driverAssigned) {
                              _cancel(context);
                            } else {
                              context.pop();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Material(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          elevation: 2,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Text(
                              '${state.distanceLabel ?? '—'} · ${state.durationLabel ?? '—'}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: _BottomPanel(
                  state: state,
                  onBook: () => _openConfirm(context),
                  onRetry: () => context
                      .read<RideBookingBloc>()
                      .add(const RideBookingSearchRetried()),
                  onCancelSearch: () => context
                      .read<RideBookingBloc>()
                      .add(const RideBookingCancelSearchRequested()),
                  onCancelRide: () => _cancel(context),
                  onSelect: (estimate) => context
                      .read<RideBookingBloc>()
                      .add(RideBookingVehicleSelected(estimate)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.state,
    required this.onBook,
    required this.onRetry,
    required this.onCancelSearch,
    required this.onCancelRide,
    required this.onSelect,
  });

  final RideBookingState state;
  final VoidCallback onBook;
  final VoidCallback onRetry;
  final VoidCallback onCancelSearch;
  final VoidCallback onCancelRide;
  final ValueChanged<FareEstimate> onSelect;

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case RideLifecycleStatus.searchingDriver:
        return _SearchingPanel(
          state: state,
          onCancel: onCancelSearch,
        );
      case RideLifecycleStatus.requestTimedOut:
      case RideLifecycleStatus.noDriversAvailable:
        return _NoDriverPanel(
          state: state,
          onRetry: onRetry,
          onCancel: onCancelSearch,
        );
      case RideLifecycleStatus.driverAssigned:
        return _DriverAssignedPanel(
          state: state,
          onCancel: onCancelRide,
        );
      default:
        return _VehiclePanel(
          state: state,
          onBook: onBook,
          onSelect: onSelect,
        );
    }
  }
}

class _VehiclePanel extends StatelessWidget {
  const _VehiclePanel({
    required this.state,
    required this.onBook,
    required this.onSelect,
  });

  final RideBookingState state;
  final VoidCallback onBook;
  final ValueChanged<FareEstimate> onSelect;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.48,
      minChildSize: 0.32,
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
              const SizedBox(height: 12),
              const RxDemoBanner(
                message:
                    'Fares and captain ETAs are estimated demo values based on your real route distance.',
              ),
              const SizedBox(height: 12),
              Text(
                state.pickup?.name ?? 'Pickup',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.secondaryText,
                    ),
              ),
              Text(
                '→ ${state.destination?.name ?? 'Destination'}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 14),
              Text(
                'Choose a ride',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 10),
              ...state.fareEstimates.map(
                (estimate) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BookingVehicleCard(
                    estimate: estimate,
                    selected: estimate.vehicle.id == state.selectedVehicleId,
                    onTap: () => onSelect(estimate),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              RxPrimaryButton(
                label: state.selectedFare == null
                    ? 'Select a vehicle'
                    : 'Book ${state.selectedFare!.vehicle.name} · ${AppConstants.currencySymbol}${state.selectedFare!.totalInr}',
                enabled: state.canConfirm,
                onPressed: onBook,
                icon: Icons.arrow_forward_rounded,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SearchingPanel extends StatelessWidget {
  const _SearchingPanel({required this.state, required this.onCancel});

  final RideBookingState state;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 16,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SearchingRadar(size: 180),
              const SizedBox(height: 12),
              Text(
                'Finding a nearby captain…',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Demo matching for ${state.selectedFare?.vehicle.name ?? 'your ride'} · ~${state.selectedFare?.etaMinutes ?? 5} min wait (simulated)',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.secondaryText,
                    ),
              ),
              const SizedBox(height: 8),
              const RxDemoBanner(
                message:
                    'Simulated driver matching — not live captain availability.',
              ),
              const SizedBox(height: AppSpacing.lg),
              RxSecondaryButton(label: 'Cancel booking', onPressed: onCancel),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoDriverPanel extends StatelessWidget {
  const _NoDriverPanel({
    required this.state,
    required this.onRetry,
    required this.onCancel,
  });

  final RideBookingState state;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final bool timedOut =
        state.status == RideLifecycleStatus.requestTimedOut;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 16,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                timedOut ? Icons.timer_off_outlined : Icons.person_off_outlined,
                size: 48,
                color: AppColors.primary,
              ),
              const SizedBox(height: 12),
              Text(
                timedOut ? 'Request timed out' : 'No captains available',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                state.message ??
                    'Demo matching ended without an assignment. You can retry.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              RxPrimaryButton(label: 'Retry search', onPressed: onRetry),
              const SizedBox(height: 8),
              RxSecondaryButton(label: 'Cancel', onPressed: onCancel),
            ],
          ),
        ),
      ),
    );
  }
}

class _DriverAssignedPanel extends StatelessWidget {
  const _DriverAssignedPanel({
    required this.state,
    required this.onCancel,
  });

  final RideBookingState state;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final driver = state.driver!;
    return DraggableScrollableSheet(
      initialChildSize: 0.42,
      minChildSize: 0.3,
      maxChildSize: 0.75,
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
              const SizedBox(height: 12),
              const RxDemoBanner(
                message:
                    'Demo captain assigned for UI preview — not a live RideX captain.',
              ),
              const SizedBox(height: 14),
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
                          '★ ${driver.rating.toStringAsFixed(2)} · ${driver.tripsCompleted} trips',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  VehicleIllustration(type: driver.vehicleType, size: 52),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _InfoRow('Vehicle', driver.vehicleModel),
                    _InfoRow('Number', driver.registrationNumber),
                    _InfoRow('ETA', '~${driver.etaMinutes} min (demo)'),
                    _InfoRow('Contact', driver.phoneMasked),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Ride OTP',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          Text(
                            driver.rideOtp,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 4,
                                  color: AppColors.primary,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    onPressed: () {
                      SnackbarUtils.show(
                        context,
                        message: 'Demo call — no real dialer opened',
                      );
                    },
                    icon: const Icon(Icons.call_rounded),
                  ),
                  IconButton.filledTonal(
                    onPressed: () {
                      SnackbarUtils.show(
                        context,
                        message: 'Safety toolkit arrives in Phase 4+',
                      );
                    },
                    icon: const Icon(Icons.shield_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              RxSecondaryButton(
                label: 'Cancel ride',
                onPressed: onCancel,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 88,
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
