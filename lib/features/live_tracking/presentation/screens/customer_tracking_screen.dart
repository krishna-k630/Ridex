import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/map_motion/tracking_session_manager.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/widgets/map/live_map_layout.dart';
import '../../../../shared/widgets/map/live_tracking_map.dart';
import '../../domain/tracking_models.dart';
import '../bloc/order_tracking_bloc.dart';

/// Live Trackzen order map: pickup, drop, animated partner, and road route.
class CustomerTrackingScreen extends StatelessWidget {
  const CustomerTrackingScreen({
    super.key,
    required this.baseUrl,
    required this.orderId,
  });

  final String baseUrl;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<OrderTrackingBloc>()
            ..add(OrderTrackingStarted(baseUrl: baseUrl, orderId: orderId)),
      child: const _TrackingView(),
    );
  }
}

class _TrackingView extends StatefulWidget {
  const _TrackingView();

  @override
  State<_TrackingView> createState() => _TrackingViewState();
}

class _TrackingViewState extends State<_TrackingView>
    with LiveMapLayout<_TrackingView> {
  static const LatLng _fallback = LatLng(17.4981, 78.3803);
  static const double _restingExtent = 0.28;

  /// Remaining distance from the rendered bike, updated by the map ~1 Hz
  /// without rebuilding the screen.
  final ValueNotifier<TrackingProgress?> _progress =
      ValueNotifier<TrackingProgress?>(null);

  @override
  void initState() {
    super.initState();
    initLiveMapLayout(_restingExtent);
  }

  @override
  void dispose() {
    disposeLiveMapLayout();
    _progress.dispose();
    super.dispose();
  }

  String _distanceLabel(OrderTrackingState state, TrackingProgress? progress) {
    if (progress != null && progress.hasRoute) {
      final double meters = progress.remainingMeters;
      if (meters < 1000) return '${meters.round()} m';
      return '${(meters / 1000).toStringAsFixed(2)} km';
    }
    return state.route?.distanceLabel ?? '—';
  }

  /// Route ETA scaled by the share of the route still ahead.
  String? _etaLabel(OrderTrackingState state, TrackingProgress? progress) {
    final RoadRoute? route = state.route;
    if (route == null) return null;
    if (progress == null || !progress.hasRoute || route.durationSeconds <= 0) {
      return route.etaLabel;
    }
    final int minutes =
        (route.durationSeconds * progress.remainingFraction / 60).ceil();
    return '${minutes < 1 ? 1 : minutes} min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<OrderTrackingBloc, OrderTrackingState>(
        buildWhen: (previous, current) => previous != current,
        builder: (context, state) {
          final MediaQueryData media = MediaQuery.of(context);
          final TrackingStage stage = state.stage;
          final LatLng initial =
              state.sample?.position ??
              state.source?.coordinates ??
              state.destination?.coordinates ??
              _fallback;
          return LayoutBuilder(
            builder: (context, constraints) {
              trackStackHeight(constraints);
              return Stack(
                children: [
                  Positioned.fill(
                    child: LiveTrackingMap(
                      route: state.route?.points ?? const <LatLng>[],
                      stage: stage,
                      initialTarget: initial,
                      sample: state.sample,
                      pickup: state.source?.coordinates,
                      pickupLabel: state.source?.label,
                      destination: state.destination?.coordinates,
                      destinationLabel: state.destination?.label,
                      obstructions: obstructions,
                      layoutSettled: layoutSettled,
                      onProgress: (p) => _progress.value = p,
                      onRerouteNeeded: (from) => context
                          .read<OrderTrackingBloc>()
                          .add(TrackingRerouteRequested(from)),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: _CircleButton(
                          icon: Icons.arrow_back_rounded,
                          onPressed: () => context.pop(),
                        ),
                      ),
                    ),
                  ),
                  if (state.errorMessage != null)
                    Positioned(
                      top: media.padding.top + 64,
                      left: 16,
                      right: 16,
                      child: Material(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Text(
                            state.errorMessage!,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    key: topOverlayKey,
                    left: 16,
                    top: media.padding.top + 68,
                    child: ValueListenableBuilder<TrackingProgress?>(
                      valueListenable: _progress,
                      builder: (context, progress, _) => _LiveEta(
                        minutes: _etaLabel(state, progress),
                        distance: _distanceLabel(state, progress),
                      ),
                    ),
                  ),
                  DraggableScrollableSheet(
                    controller: sheet,
                    initialChildSize: _restingExtent,
                    minChildSize: 0.22,
                    maxChildSize: 0.55,
                    snap: true,
                    snapSizes: const [0.22, _restingExtent, 0.55],
                    builder: (context, scrollController) {
                      return ValueListenableBuilder<TrackingProgress?>(
                        valueListenable: _progress,
                        builder: (context, progress, _) => _TrackingCard(
                          state: state,
                          distanceLabel: _distanceLabel(state, progress),
                          etaLabel: _etaLabel(state, progress),
                          expanded: sheetExtent > 0.40,
                          scrollController: scrollController,
                          onRefresh: state.refreshingRoute
                              ? null
                              : () => context.read<OrderTrackingBloc>().add(
                                  const TrackingRefreshRequested(),
                                ),
                        ),
                      );
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 3,
      child: IconButton(onPressed: onPressed, icon: Icon(icon)),
    );
  }
}

class _LiveEta extends StatelessWidget {
  const _LiveEta({required this.minutes, required this.distance});

  final String? minutes;
  final String distance;

  @override
  Widget build(BuildContext context) {
    if ((minutes == null || minutes == '—') && distance == '—') {
      return const SizedBox.shrink();
    }
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              minutes ?? '—',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              '$distance away',
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackingCard extends StatelessWidget {
  const _TrackingCard({
    required this.state,
    required this.distanceLabel,
    required this.etaLabel,
    required this.onRefresh,
    required this.scrollController,
    required this.expanded,
  });

  final OrderTrackingState state;
  final String distanceLabel;
  final String? etaLabel;
  final VoidCallback? onRefresh;
  final ScrollController scrollController;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final Color pillColor = switch (state.link) {
      TrackingLinkStatus.live => AppColors.success,
      TrackingLinkStatus.stale => AppColors.secondary,
      TrackingLinkStatus.reconnecting => AppColors.secondary,
      TrackingLinkStatus.offline => AppColors.secondaryText,
      TrackingLinkStatus.error => AppColors.error,
      TrackingLinkStatus.connecting => AppColors.secondary,
    };
    final String trip =
        '${state.source?.label ?? 'Pickup'} → ${state.destination?.label ?? 'Drop'}';
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      elevation: 8,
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
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: pillColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  state.pillLabel,
                  style: TextStyle(
                    color: pillColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                state.deliveryPartnerId ?? 'Partner',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (expanded) ...[
            const SizedBox(height: 12),
            Text(
              trip,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _Stat(label: 'Distance', value: distanceLabel),
                _Stat(label: 'ETA', value: etaLabel ?? '—'),
                _Stat(label: 'Speed', value: state.speedLabel),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: onRefresh,
              child: Text(
                state.refreshingRoute ? 'Refreshing route…' : 'Refresh route',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
