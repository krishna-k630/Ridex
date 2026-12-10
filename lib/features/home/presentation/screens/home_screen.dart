import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../shared/models/place_location.dart';
import '../../../../shared/widgets/map/ridex_map_view.dart';
import '../../../../shared/widgets/rx_error_state.dart';
import '../../../../shared/widgets/rx_loading_indicator.dart';
import '../../../active_ride/domain/repositories/active_ride_repository.dart';
import '../../../active_ride/presentation/bloc/ride_bloc.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../location_search/presentation/bloc/location_search_bloc.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../../../ride_booking/domain/entities/ride_booking_args.dart';
import '../../../ride_booking/domain/entities/ride_lifecycle.dart';
import '../../../saved_places/domain/entities/saved_address.dart';
import '../bloc/home_bloc.dart';
import '../cubit/partner_availability_cubit.dart';
import '../widgets/home_bottom_sheet.dart';
import '../widgets/home_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  ActiveRide? _restorableRide;
  bool _acceptingPartnerRide = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkActiveRide();
    // Discover live partner presence for the home Accept ride CTA.
    unawaited(sl<PartnerAvailabilityCubit>().start());
  }

  Future<void> _checkActiveRide() async {
    final ActiveRide? ride = await sl<ActiveRideRepository>().restore();
    if (!mounted) return;
    if (ride != null && !ride.status.isTerminal) {
      setState(() => _restorableRide = ride);
      final RideBloc rideBloc = sl<RideBloc>();
      if (rideBloc.state.ride == null) {
        // Keep persisted ride available; user resumes via banner.
      }
    } else {
      setState(() => _restorableRide = null);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final HomeState home = context.read<HomeBloc>().state;
      if (home.locationPermissionDenied || home.currentLocation == null) {
        context.read<HomeBloc>().add(const HomeRecenterRequested());
      }
      _checkActiveRide();
    }
  }

  Future<void> _openSearch(
    BuildContext context, {
    required LocationSelectionMode mode,
  }) async {
    final Object? result = await context.push(
      RoutePaths.locationSearch,
      extra: mode,
    );
    if (!context.mounted || result is! PlaceLocation) return;

    final HomeBloc bloc = context.read<HomeBloc>();
    switch (mode) {
      case LocationSelectionMode.pickup:
        bloc.add(HomePickupUpdated(result));
      case LocationSelectionMode.destination:
        bloc.add(HomeDestinationUpdated(result));
      case LocationSelectionMode.stop:
        bloc.add(HomeStopAdded(result));
      case LocationSelectionMode.savedPlace:
        break;
    }
  }

  Future<void> _acceptPartnerRide(BuildContext context) async {
    if (_acceptingPartnerRide) return;
    AppLogger.i('Home', 'Accept partner ride button pressed');
    setState(() => _acceptingPartnerRide = true);
    try {
      final String orderId =
          sl<PartnerAvailabilityCubit>().state.orderId ?? EnvConfig.backendOrderId;
      AppLogger.i('Home', 'Opening live tracking orderId=$orderId');
      if (!context.mounted) return;
      await context.push(
        '${RoutePaths.liveTracking}?orderId=${Uri.encodeQueryComponent(orderId)}',
      );
      if (mounted) await _checkActiveRide();
    } catch (error) {
      AppLogger.e('Home', 'Accept partner ride failed', error);
      if (context.mounted) {
        SnackbarUtils.show(
          context,
          message: 'Could not start partner ride: $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _acceptingPartnerRide = false);
    }
  }

  void _onContinue(BuildContext context, HomeState state) {
    if (state.pickup == null ||
        state.destination == null ||
        state.routePoints.length < 2 ||
        state.routeDistanceMeters == null ||
        state.routeDurationSeconds == null) {
      SnackbarUtils.show(
        context,
        message:
            'Road route unavailable. Set pickup and destination again.',
        isError: true,
      );
      return;
    }

    context.push(
      RoutePaths.rideBooking,
      extra: RideBookingArgs(
        pickup: state.pickup!,
        destination: state.destination!,
        stops: state.stops,
        routePoints: state.routePoints,
        distanceMeters: state.routeDistanceMeters!,
        durationSeconds: state.routeDurationSeconds!,
        preferredCategoryId: state.selectedCategoryId,
        couponCode: state.lastOfferCode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String userName =
        context.watch<AuthBloc>().state.user?.fullName.split(' ').first ??
            'Rider';

    return BlocConsumer<HomeBloc, HomeState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        SnackbarUtils.show(context, message: state.message!);
      },
      builder: (context, state) {
        if (state.status == HomeStatus.loading ||
            state.status == HomeStatus.initial) {
          return const Scaffold(
            body: RxLoadingIndicator(message: 'Finding your location…'),
          );
        }

        if (state.status == HomeStatus.failure) {
          return Scaffold(
            body: RxErrorState(
              message: state.message ?? 'Unable to load home',
              onRetry: () =>
                  context.read<HomeBloc>().add(const HomeRefreshed()),
            ),
          );
        }

        final double sheetPeek = MediaQuery.sizeOf(context).height * 0.42;

        return BlocProvider.value(
          value: sl<PartnerAvailabilityCubit>(),
          child: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: RidexMapView(
                  camera: state.camera,
                  pickup: state.pickup,
                  destination: state.destination,
                  stops: state.stops,
                  route: state.routePoints,
                  showRecenterButton: false,
                  myLocationEnabled: true,
                  fitRoute: state.routePoints.length >= 2,
                  onCameraChanged: (camera) =>
                      context.read<HomeBloc>().add(HomeCameraMoved(camera)),
                  onRecenter: () => context
                      .read<HomeBloc>()
                      .add(const HomeRecenterRequested()),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: sheetPeek + 40,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Theme.of(context)
                              .colorScheme
                              .surface
                              .withValues(alpha: 0.35),
                          Theme.of(context)
                              .colorScheme
                              .surface
                              .withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HomeHeader(
                      userName: userName,
                      currentLocation: state.currentLocation,
                      onLocationTap: () => _openSearch(
                        context,
                        mode: LocationSelectionMode.pickup,
                      ),
                    ),
                    if (state.locationPermissionDenied)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: _LocationPermissionBanner(
                          permanentlyDenied: state.locationPermanentlyDenied,
                          onOpenSettings: () => context
                              .read<HomeBloc>()
                              .add(const HomeOpenLocationSettingsRequested()),
                          onRetry: () => context
                              .read<HomeBloc>()
                              .add(const HomeRecenterRequested()),
                        ),
                      ),
                    if (state.status == HomeStatus.locating)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                right: 16,
                bottom: sheetPeek + 12,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => context
                        .read<HomeBloc>()
                        .add(const HomeRecenterRequested()),
                    child: Ink(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).colorScheme.surface,
                        border: Border.all(
                          color: AppColors.border.withValues(alpha: 0.85),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                AppColors.primaryText.withValues(alpha: 0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.my_location_rounded,
                        color: Color(0xFF1C1A17),
                      ),
                    ),
                  ),
                ),
              ),
              if (state.hasTripReady && state.routeDistanceLabel != null)
                Positioned(
                  left: 16,
                  bottom: sheetPeek + 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryText.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      '${state.routeDistanceLabel} · ${state.routeDurationLabel}'
                      '${state.estimatedFareInr != null ? ' · ≈ ₹${state.estimatedFareInr}' : ''}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                )
              else if (state.lastOfferCode != null)
                Positioned(
                  left: 16,
                  bottom: sheetPeek + 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.secondary.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      'Coupon ${state.lastOfferCode}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
              HomeBottomSheet(
                state: state,
                onResumeRide: _restorableRide == null
                    ? null
                    : () {
                        final ActiveRide ride = _restorableRide!;
                        context.push(RoutePaths.activeRide, extra: ride);
                      },
                resumeStatus: _restorableRide?.status.label,
                acceptingPartnerRide: _acceptingPartnerRide,
                onAcceptPartnerRide: () => _acceptPartnerRide(context),
                onWhereTo: () => _openSearch(
                  context,
                  mode: LocationSelectionMode.destination,
                ),
                onPickupTap: () => _openSearch(
                  context,
                  mode: LocationSelectionMode.pickup,
                ),
                onCategorySelected: (id) =>
                    context.read<HomeBloc>().add(HomeCategorySelected(id)),
                onSavedTap: (SavedAddress address) {
                  context.read<HomeBloc>().add(
                        HomeDestinationUpdated(address.toPlaceLocation()),
                      );
                },
                onRecentTap: (place) {
                  context.read<HomeBloc>().add(HomeDestinationUpdated(place));
                },
                onOfferTap: (offer) {
                  context.read<HomeBloc>().add(HomeOfferTapped(offer));
                },
                onSwap: () =>
                    context.read<HomeBloc>().add(const HomeLocationsSwapped()),
                onAddStop: () => _openSearch(
                  context,
                  mode: LocationSelectionMode.stop,
                ),
                onContinue: () => _onContinue(context, state),
                onClearDestination: () => context
                    .read<HomeBloc>()
                    .add(const HomeClearTripSelection()),
              ),
            ],
          ),
        ),
        );
      },
    );
  }
}

class _LocationPermissionBanner extends StatelessWidget {
  const _LocationPermissionBanner({
    required this.permanentlyDenied,
    required this.onOpenSettings,
    required this.onRetry,
  });

  final bool permanentlyDenied;
  final VoidCallback onOpenSettings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            const Icon(Icons.location_off_rounded, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                permanentlyDenied
                    ? 'Location access is blocked. Enable it in settings to set your pickup.'
                    : 'Allow location access to detect your pickup automatically.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            TextButton(
              onPressed: permanentlyDenied ? onOpenSettings : onRetry,
              child: Text(permanentlyDenied ? 'Settings' : 'Allow'),
            ),
          ],
        ),
      ),
    );
  }
}
