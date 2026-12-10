import 'dart:async';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../services/realtime/realtime_events.dart';
import '../../../../shared/map_motion/map_animation_config.dart';
import '../../../../shared/map_motion/tracking_session_manager.dart';
import '../../../../shared/widgets/map/live_map_layout.dart';
import '../../../../shared/widgets/map/live_tracking_map.dart';
import '../../../../shared/widgets/map/map_vehicle_kind.dart';
import '../../../home/domain/entities/vehicle_category.dart';
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../../../ride_booking/domain/entities/assigned_driver.dart';
import '../../../ride_booking/domain/entities/cancellation_reason.dart';
import '../../../ride_booking/domain/entities/ride_lifecycle.dart';
import '../../../ride_booking/presentation/widgets/cancellation_reason_sheet.dart';
import '../bloc/ride_bloc.dart';
import '../cubit/realtime_connection_cubit.dart';
import '../widgets/active_ride_sheet.dart';
import '../widgets/ride_status_chip.dart';

class ActiveRideScreen extends StatefulWidget {
  const ActiveRideScreen({super.key, this.initialRide});

  final ActiveRide? initialRide;

  @override
  State<ActiveRideScreen> createState() => _ActiveRideScreenState();
}

class _ActiveRideScreenState extends State<ActiveRideScreen> {
  late final RideBloc _rideBloc;

  @override
  void initState() {
    super.initState();
    _rideBloc = sl<RideBloc>();
    final ActiveRide? ride = widget.initialRide;
    if (ride != null) {
      _rideBloc.add(RideSessionStarted(ride));
    } else if (_rideBloc.state.ride == null) {
      _rideBloc.add(const RideRestoreRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<RideBloc>.value(value: _rideBloc),
        BlocProvider.value(value: sl<RealtimeConnectionCubit>()),
      ],
      child: const _ActiveRideView(),
    );
  }
}

class _ActiveRideView extends StatefulWidget {
  const _ActiveRideView();

  @override
  State<_ActiveRideView> createState() => _ActiveRideViewState();
}

class _ActiveRideViewState extends State<_ActiveRideView>
    with LiveMapLayout<_ActiveRideView> {
  static const double _collapsed = 0.22;
  static const double _resting = 0.28;
  static const double _expanded = 0.55;

  @override
  void initState() {
    super.initState();
    initLiveMapLayout(_resting);
  }

  @override
  void dispose() {
    disposeLiveMapLayout();
    super.dispose();
  }

  static TrackingStage _stageFor(RideLifecycleStatus status) {
    return switch (status) {
      RideLifecycleStatus.captainArrived ||
      RideLifecycleStatus.awaitingOtp ||
      RideLifecycleStatus.otpVerified => TrackingStage.atPickup,
      RideLifecycleStatus.rideStarted ||
      RideLifecycleStatus.rideInProgress ||
      RideLifecycleStatus.destinationApproaching ||
      RideLifecycleStatus.destinationReached => TrackingStage.toDestination,
      RideLifecycleStatus.rideCompleted => TrackingStage.completed,
      RideLifecycleStatus.rideCancelled ||
      RideLifecycleStatus.error => TrackingStage.cancelled,
      _ => TrackingStage.toPickup,
    };
  }

  Future<void> _cancel(BuildContext context) async {
    final CancellationReason? reason = await showCancellationReasonSheet(
      context,
    );
    if (reason == null || !context.mounted) return;
    context.read<RideBloc>().add(RideCancelRequested(reason));
  }

  Future<void> _callDemo(BuildContext context, AssignedDriver driver) async {
    final Uri? tel = Uri.tryParse(
      'tel:${driver.phoneMasked.replaceAll('X', '0')}',
    );
    if (tel != null && await canLaunchUrl(tel)) {
      await launchUrl(tel);
    } else if (context.mounted) {
      SnackbarUtils.show(
        context,
        message: 'Demo call — dialer unavailable for ${driver.phoneMasked}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<RideBloc, RideState>(
          listenWhen: (p, c) => p.status != c.status,
          listener: (context, state) {
            if (state.message != null &&
                state.status != RideLifecycleStatus.rideCompleted) {
              SnackbarUtils.show(context, message: state.message!);
            }
            if (state.status == RideLifecycleStatus.rideCompleted) {
              final ActiveRide? completed = state.ride;
              context.go(RoutePaths.rideCompleted, extra: completed);
            }
            if (state.status == RideLifecycleStatus.rideCancelled) {
              context.go(RoutePaths.home);
            }
          },
        ),
      ],
      child: BlocBuilder<RideBloc, RideState>(
        builder: (context, state) {
          final ActiveRide? ride = state.ride;
          if (ride == null && state.rideMissing) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) context.go(RoutePaths.home);
            });
            return const Scaffold(body: SizedBox.shrink());
          }
          if (ride == null && state.status == RideLifecycleStatus.idle) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final AssignedDriver? driver = ride?.driver;
          final bool tracking = state.status.isActiveTracking;
          final bool inTrip =
              state.status == RideLifecycleStatus.rideInProgress ||
              state.status == RideLifecycleStatus.rideStarted ||
              state.status == RideLifecycleStatus.destinationApproaching;
          final bool arrived =
              state.status == RideLifecycleStatus.awaitingOtp ||
              state.status == RideLifecycleStatus.captainArrived;
          final MediaQueryData media = MediaQuery.of(context);
          final RideLifecycleStatus effective =
              state.status == RideLifecycleStatus.reconnecting ||
                  state.status == RideLifecycleStatus.connectionLost
              ? (ride?.status ?? RideLifecycleStatus.captainApproaching)
              : state.status;
          final TrackingStage stage = _stageFor(effective);

          return Scaffold(
            body: LayoutBuilder(
              builder: (context, constraints) {
                trackStackHeight(constraints);
                return Stack(
                  children: [
                    Positioned.fill(
                      child: LiveTrackingMap(
                        route: state.activePolyline,
                        previewRoute: state.previewPolyline,
                        stage: tracking || stage.ended
                            ? stage
                            : TrackingStage.toPickup,
                        initialTarget:
                            state.driverPose?.coordinates ??
                            ride?.driver?.coordinates ??
                            state.camera.center,
                        sample: state.driverPose?.sample,
                        pickup: ride?.pickup.coordinates,
                        pickupLabel: ride?.pickup.name,
                        destination: ride?.destination.coordinates,
                        destinationLabel: ride?.destination.name,
                        vehicleKind: _mapVehicle(
                          driver?.vehicleType ?? ride?.vehicle.type,
                        ),
                        obstructions: obstructions,
                        layoutSettled: layoutSettled,
                        onRerouteNeeded: (from) => context.read<RideBloc>().add(
                          RideRerouteRequested(from),
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Material(
                                  color: Theme.of(context).colorScheme.surface,
                                  shape: const CircleBorder(),
                                  elevation: 2,
                                  child: IconButton(
                                    icon: const Icon(Icons.arrow_back_rounded),
                                    onPressed: () =>
                                        context.go(RoutePaths.home),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: RideStatusChip(status: state.status),
                                ),
                                const SizedBox(width: 8),
                                Builder(
                                  builder: (context) {
                                    // Drive chip from RideBloc — RealtimeConnectionCubit
                                    // stays on the Socket service even after demo fallback.
                                    final RealtimeConnectionStatus conn =
                                        state.connectionStatus;
                                    final bool live =
                                        conn ==
                                            RealtimeConnectionStatus.demoMode ||
                                        conn ==
                                            RealtimeConnectionStatus.connected;
                                    // Debug builds: long-press starts a replay along the
                                    // route to check bike motion without moving the phone.
                                    return GestureDetector(
                                      onLongPress: kReleaseMode
                                          ? null
                                          : () => context.read<RideBloc>().add(
                                              const RideDebugReplayToggled(),
                                            ),
                                      child: Material(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.surface,
                                        borderRadius: BorderRadius.circular(20),
                                        elevation: 2,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 8,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.circle,
                                                size: 8,
                                                color: live
                                                    ? AppColors.success
                                                    : AppColors.error,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                state.debugReplay
                                                    ? 'Replay'
                                                    : conn ==
                                                          RealtimeConnectionStatus
                                                              .demoMode
                                                    ? 'Demo'
                                                    : live
                                                    ? 'Live'
                                                    : 'Offline',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            if (state.isDemoTracking) ...[
                              const SizedBox(height: 8),
                              const RxDemoBanner(
                                message:
                                    'Demo Tracking — captain moves along your real road route. Not live Captain App GPS.',
                              ),
                            ],
                            if (state.lastUpdateAt != null) ...[
                              const SizedBox(height: 6),
                              _LastUpdateLabel(at: state.lastUpdateAt!),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      key: topOverlayKey,
                      left: 16,
                      top: media.padding.top + 72,
                      child: _FloatingEta(
                        minutes:
                            state.driverPose?.etaLabel ??
                            (driver == null
                                ? null
                                : '${driver.etaMinutes} min'),
                        distance:
                            state.driverPose?.remainingLabel ??
                            state.routeDistanceLabel,
                      ),
                    ),
                    DraggableScrollableSheet(
                      controller: sheet,
                      initialChildSize: _resting,
                      minChildSize: _collapsed,
                      maxChildSize: _expanded,
                      snap: true,
                      snapSizes: const [_collapsed, _resting, _expanded],
                      builder: (context, scrollController) {
                        return ActiveRideSheet(
                          state: state,
                          inTrip: inTrip,
                          expanded: sheetExtent > 0.40,
                          scrollController: scrollController,
                          onCall: driver == null
                              ? null
                              : () => _callDemo(context, driver),
                          onChat: () => context.push(
                            RoutePaths.rideChat,
                            extra: ride?.id,
                          ),
                          onSafety: () => context.push(
                            RoutePaths.safetyCentre,
                            extra: ride,
                          ),
                          onCancel: () => _cancel(context),
                          onShare: () => context.push(
                            RoutePaths.safetyCentre,
                            extra: ride,
                          ),
                          onSimulateVerify: arrived && state.isDemoTracking
                              ? () => context.read<RideBloc>().add(
                                  const RideSimulateOtpVerified(),
                                )
                              : null,
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  MapVehicleKind _mapVehicle(VehicleType? type) {
    return switch (type) {
      VehicleType.auto => MapVehicleKind.auto,
      VehicleType.miniCab => MapVehicleKind.miniCab,
      VehicleType.sedan => MapVehicleKind.sedan,
      VehicleType.suv => MapVehicleKind.suv,
      VehicleType.bike || null => MapVehicleKind.bike,
    };
  }
}

class _FloatingEta extends StatelessWidget {
  const _FloatingEta({required this.minutes, required this.distance});

  final String? minutes;
  final String? distance;

  @override
  Widget build(BuildContext context) {
    if (minutes == null && distance == null) return const SizedBox.shrink();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      elevation: 3,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              minutes ?? '—',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (distance != null)
              Text(
                '$distance away',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.secondaryText),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Last update" line that turns into a delayed-location warning when no
/// captain fix has arrived for a while. Rebuilds itself once a second, so
/// the screen does not.
class _LastUpdateLabel extends StatefulWidget {
  const _LastUpdateLabel({required this.at});

  final DateTime at;

  @override
  State<_LastUpdateLabel> createState() => _LastUpdateLabelState();
}

class _LastUpdateLabelState extends State<_LastUpdateLabel> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _format(DateTime t) {
    final DateTime local = t.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final int age = DateTime.now().difference(widget.at).inSeconds;
    final bool stale = age > MapAnimationConfig.staleAfter.inSeconds;
    return Text(
      stale
          ? 'Location delayed · last update ${age}s ago'
          : 'Last update · ${_format(widget.at)}',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: stale ? AppColors.error : AppColors.secondaryText,
        fontWeight: stale ? FontWeight.w700 : null,
      ),
    );
  }
}
