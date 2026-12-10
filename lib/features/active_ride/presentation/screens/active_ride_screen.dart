import 'dart:async';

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
import '../../../../shared/widgets/map/map_vehicle_kind.dart';
import '../../../../shared/widgets/map/ridex_map_view.dart';
import '../../../home/domain/entities/vehicle_category.dart';
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../../../ride_booking/domain/entities/assigned_driver.dart';
import '../../../ride_booking/domain/entities/cancellation_reason.dart';
import '../../../ride_booking/domain/entities/ride_lifecycle.dart';
import '../../../ride_booking/presentation/widgets/cancellation_reason_sheet.dart';
import '../bloc/driver_tracking_bloc.dart';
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
  late final DriverTrackingBloc _trackingBloc;
  int _followEpoch = 0;

  void _locatePartner() {
    setState(() => _followEpoch++);
    _rideBloc.add(const RideRecenterRequested());
  }

  @override
  void initState() {
    super.initState();
    _rideBloc = sl<RideBloc>();
    _trackingBloc = DriverTrackingBloc();
    final ActiveRide? ride = widget.initialRide;
    if (ride != null) {
      _rideBloc.add(RideSessionStarted(ride));
    } else if (_rideBloc.state.ride == null) {
      _rideBloc.add(const RideRestoreRequested());
    }
  }

  @override
  void dispose() {
    _trackingBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<RideBloc>.value(value: _rideBloc),
        BlocProvider<DriverTrackingBloc>.value(value: _trackingBloc),
        BlocProvider.value(value: sl<RealtimeConnectionCubit>()),
      ],
      child: _ActiveRideView(
        followEpoch: _followEpoch,
        onLocatePartner: _locatePartner,
      ),
    );
  }
}

class _ActiveRideView extends StatefulWidget {
  const _ActiveRideView({
    required this.followEpoch,
    required this.onLocatePartner,
  });

  final int followEpoch;
  final VoidCallback onLocatePartner;

  @override
  State<_ActiveRideView> createState() => _ActiveRideViewState();
}

class _ActiveRideViewState extends State<_ActiveRideView> {
  static const double _collapsed = 0.22;
  static const double _resting = 0.28;
  static const double _expanded = 0.55;

  final DraggableScrollableController _sheet = DraggableScrollableController();
  final GlobalKey _headerKey = GlobalKey();
  final GlobalKey _etaKey = GlobalKey();
  final GlobalKey _recenterKey = GlobalKey();
  final GlobalKey _sheetKey = GlobalKey();
  double _extent = _resting;
  EdgeInsets _overlayPadding = EdgeInsets.zero;
  Timer? _paddingTimer;

  @override
  void initState() {
    super.initState();
    _sheet.addListener(_onSheetMoved);
  }

  void _onSheetMoved() {
    if (!_sheet.isAttached) return;
    final double next = _sheet.size;
    if ((next - _extent).abs() < 0.012) return;
    _extent = next;
    _paddingTimer?.cancel();
    _paddingTimer = Timer(const Duration(milliseconds: 90), () {
      if (mounted) setState(() {});
    });
  }

  EdgeInsets _mapPadding(MediaQueryData media) {
    if (_overlayPadding != EdgeInsets.zero) return _overlayPadding;
    final double sheet = (_sheet.isAttached ? _sheet.size : _extent) * media.size.height;
    return EdgeInsets.fromLTRB(16, media.padding.top + 64, 16, sheet);
  }

  void _syncOverlayPadding() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final MediaQueryData media = MediaQuery.of(context);
      final double sheet = (_sheet.isAttached ? _sheet.size : _extent) * media.size.height;
      final double top = media.padding.top + 64;
      final EdgeInsets next = EdgeInsets.fromLTRB(16, top, 16, sheet);
      if (_overlayPadding != EdgeInsets.zero &&
          (next.top - _overlayPadding.top).abs() < 4 &&
          (next.bottom - _overlayPadding.bottom).abs() < 4 &&
          (next.right - _overlayPadding.right).abs() < 4) {
        return;
      }
      setState(() => _overlayPadding = next);
    });
  }

  @override
  void dispose() {
    _paddingTimer?.cancel();
    _sheet.removeListener(_onSheetMoved);
    _sheet.dispose();
    super.dispose();
  }

  Future<void> _cancel(BuildContext context) async {
    final CancellationReason? reason =
        await showCancellationReasonSheet(context);
    if (reason == null || !context.mounted) return;
    context.read<RideBloc>().add(RideCancelRequested(reason));
  }

  Future<void> _callDemo(BuildContext context, AssignedDriver driver) async {
    final Uri? tel =
        Uri.tryParse('tel:${driver.phoneMasked.replaceAll('X', '0')}');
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
          listenWhen: (p, c) => p.driverPose != c.driverPose,
          listener: (context, state) {
            final pose = state.driverPose;
            if (pose != null) {
              context.read<DriverTrackingBloc>().add(DriverPoseUpdated(pose));
            }
          },
        ),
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
          final EdgeInsets mapPadding = _mapPadding(media);
          final double visibleHeight =
              (media.size.height - mapPadding.top - mapPadding.bottom)
                  .clamp(160, media.size.height);
          _syncOverlayPadding();

          return Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: RidexMapView(
                    camera: state.camera,
                    pickup: ride?.pickup,
                    destination: ride?.destination,
                    stops: ride?.stops ?? const [],
                    route: state.activePolyline,
                    routeColor: state.usesBackendRoute
                        ? const Color(0xFF2563EB)
                        : null,
                    // Never fit the whole route on the live tracking camera.
                    fitRoute: false,
                    followEpoch: widget.followEpoch,
                    mapPadding: mapPadding,
                    visibleMapHeight: visibleHeight,
                    rideStarted: inTrip,
                    cameraStage: state.status,
                    followDriver: tracking &&
                        state.followCaptain &&
                        state.driverPose != null,
                    smoothDriverMotion: tracking,
                    trimTraveledRoute: tracking,
                    fitPadding: MapAnimationConfig.routeFramePadding,
                    vehicleKind: _mapVehicle(
                      driver?.vehicleType ?? ride?.vehicle.type,
                    ),
                    // Bike marker position comes from location:update → driverPose.
                    driverPosition: state.driverPose?.coordinates,
                    driverHeadingDegrees:
                        state.driverPose?.headingDegrees ?? 0,
                    driverSpeedMps: state.driverPose?.speedMps ?? 0,
                    driverAccuracyMeters:
                        state.driverPose?.accuracyMeters ?? 12,
                    showRecenterButton: false,
                    // Keep device blue-dot off so it is not mistaken for partner GPS.
                    myLocationEnabled: false,
                    onRecenter: () => context
                        .read<RideBloc>()
                        .add(const RideRecenterRequested()),
                    onCameraChanged: (camera) => context
                        .read<RideBloc>()
                        .add(RideCameraMoved(camera)),
                  ),
                ),
                SafeArea(
                  key: _headerKey,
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
                                onPressed: () => context.go(RoutePaths.home),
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
                                final bool live = conn ==
                                        RealtimeConnectionStatus.demoMode ||
                                    conn == RealtimeConnectionStatus.connected;
                                return Material(
                                  color:
                                      Theme.of(context).colorScheme.surface,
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
                                          conn ==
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
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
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
                          Text(
                            'Last update · ${_formatTime(state.lastUpdateAt!)}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: AppColors.secondaryText),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Positioned(
                  key: _etaKey,
                  left: 16,
                  top: media.padding.top + 72,
                  child: _FloatingEta(
                    minutes: state.driverPose?.etaLabel ??
                        (driver == null ? null : '${driver.etaMinutes} min'),
                    distance: state.driverPose?.remainingLabel ??
                        state.routeDistanceLabel,
                  ),
                ),
                Positioned(
                  key: _recenterKey,
                  right: 16,
                  bottom: mapPadding.bottom + 16,
                  child: Material(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkSurface
                        : Colors.white,
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: IconButton(
                      tooltip: 'Recenter on captain',
                      icon: const Icon(Icons.my_location_rounded),
                      onPressed: widget.onLocatePartner,
                    ),
                  ),
                ),
                DraggableScrollableSheet(
                  controller: _sheet,
                  initialChildSize: _resting,
                  minChildSize: _collapsed,
                  maxChildSize: _expanded,
                  snap: true,
                  snapSizes: const [_collapsed, _resting, _expanded],
                  builder: (context, scrollController) {
                    return ActiveRideSheet(
                      key: _sheetKey,
                      state: state,
                      inTrip: inTrip,
                      expanded: _extent > 0.40,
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
                          ? () => context
                              .read<RideBloc>()
                              .add(const RideSimulateOtpVerified())
                          : null,
                    );
                  },
                ),
              ],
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

  String _formatTime(DateTime t) {
    final String h = t.hour.toString().padLeft(2, '0');
    final String m = t.minute.toString().padLeft(2, '0');
    final String s = t.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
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
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            if (distance != null)
              Text(
                '$distance away',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.secondaryText,
                    ),
              ),
          ],
        ),
      ),
    );
  }
}
