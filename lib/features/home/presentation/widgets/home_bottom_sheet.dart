import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/place_location.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../ride_booking/domain/entities/fare_estimate.dart';
import '../../../ride_booking/presentation/widgets/booking_vehicle_card.dart';
import '../../../saved_places/domain/entities/saved_address.dart';
import '../../domain/entities/promo_offer.dart';
import '../../domain/entities/vehicle_category.dart';
import '../bloc/home_bloc.dart';
import '../cubit/partner_availability_cubit.dart';
import 'promo_banner.dart';
import 'vehicle_category_card.dart';
import 'where_to_field.dart';

class HomeBottomSheet extends StatefulWidget {
  const HomeBottomSheet({
    super.key,
    required this.state,
    this.onResumeRide,
    this.resumeStatus,
    this.onAcceptPartnerRide,
    this.acceptingPartnerRide = false,
    required this.onWhereTo,
    required this.onPickupTap,
    required this.onCategorySelected,
    required this.onSavedTap,
    required this.onRecentTap,
    required this.onOfferTap,
    required this.onSwap,
    required this.onAddStop,
    required this.onContinue,
    required this.onClearDestination,
  });

  final HomeState state;
  final VoidCallback? onResumeRide;
  final String? resumeStatus;
  final VoidCallback? onAcceptPartnerRide;
  final bool acceptingPartnerRide;
  final VoidCallback onWhereTo;
  final VoidCallback onPickupTap;
  final ValueChanged<String> onCategorySelected;
  final ValueChanged<SavedAddress> onSavedTap;
  final ValueChanged<PlaceLocation> onRecentTap;
  final ValueChanged<PromoOffer> onOfferTap;
  final VoidCallback onSwap;
  final VoidCallback onAddStop;
  final VoidCallback onContinue;
  final VoidCallback onClearDestination;

  @override
  State<HomeBottomSheet> createState() => _HomeBottomSheetState();
}

class _HomeBottomSheetState extends State<HomeBottomSheet> {
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  bool _wasTripReady = false;

  @override
  void didUpdateWidget(covariant HomeBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool ready = widget.state.hasTripReady;
    if (ready && !_wasTripReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_sheetController.isAttached) return;
        _sheetController.animateTo(
          0.62,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      });
    }
    _wasTripReady = ready;
  }

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HomeState state = widget.state;
    final bool tripReady = state.hasTripReady;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return DraggableScrollableSheet(
      controller: _sheetController,
      initialChildSize: tripReady ? 0.58 : 0.44,
      minChildSize: 0.30,
      maxChildSize: 0.92,
      snap: true,
      snapSizes: tripReady
          ? const [0.30, 0.58, 0.92]
          : const [0.30, 0.44, 0.92],
      builder: (context, scrollController) {
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryText.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            child: ColoredBox(
              color: isDark ? AppColors.darkSurface : AppColors.surface,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                      children: [
                        Center(
                          child: Container(
                            width: 42,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFFD9D3C8),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (widget.onResumeRide != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ResumeRideButton(
                              status: widget.resumeStatus,
                              onTap: widget.onResumeRide!,
                            ),
                          )
                        else
                          _PartnerAcceptButton(
                            accepting: widget.acceptingPartnerRide,
                            onAccept: widget.onAcceptPartnerRide,
                          ),
                        WhereToField(
                          destination: state.destination,
                          onTap: widget.onWhereTo,
                        ),
                        const SizedBox(height: 14),
                        _TripTimeline(
                          pickup: state.pickup,
                          destination: state.destination,
                          stops: state.stops,
                          onPickupTap: widget.onPickupTap,
                          onDestinationTap: widget.onWhereTo,
                          onSwap: widget.onSwap,
                          onAddStop: widget.onAddStop,
                          onClearDestination: widget.onClearDestination,
                        ),
                        const SizedBox(height: 14),
                        _SavedPlacesActions(
                          home: state.savedHome,
                          work: state.savedWork,
                          onSavedTap: widget.onSavedTap,
                        ),
                        if (tripReady) ...[
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Text(
                                'Choose a ride',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const Spacer(),
                              if (state.routeDistanceLabel != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${state.routeDistanceLabel} · ${state.routeDurationLabel}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Live road distance · demo fares & captain ETAs',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.secondaryText,
                                    ),
                          ),
                          const SizedBox(height: 12),
                          if (state.fareEstimates.isNotEmpty)
                            ...state.fareEstimates.map(
                              (FareEstimate estimate) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: BookingVehicleCard(
                                  estimate: estimate,
                                  selected: estimate.vehicle.id ==
                                      state.selectedCategoryId,
                                  onTap: () => widget
                                      .onCategorySelected(estimate.vehicle.id),
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 148,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: state.categories.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, index) {
                                  final VehicleCategory category =
                                      state.categories[index];
                                  return VehicleCategoryCard(
                                    category: category,
                                    selected: category.id ==
                                        state.selectedCategoryId,
                                    onTap: () => widget
                                        .onCategorySelected(category.id),
                                  );
                                },
                              ),
                            ),
                        ] else ...[
                          const SizedBox(height: 22),
                          Text(
                            'Ride options',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 148,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: state.categories.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                final VehicleCategory category =
                                    state.categories[index];
                                return VehicleCategoryCard(
                                  category: category,
                                  selected:
                                      category.id == state.selectedCategoryId,
                                  onTap: () =>
                                      widget.onCategorySelected(category.id),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'Recent destinations',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          if (state.recentDestinations.isEmpty)
                            Text(
                              'Search a destination to build your recent list.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppColors.secondaryText),
                            )
                          else
                            ...state.recentDestinations.take(4).map(
                                  (place) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.history_rounded,
                                            color: AppColors.primary,
                                            size: 18,
                                          ),
                                        ),
                                        title: Text(
                                          place.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        subtitle: Text(
                                          place.address,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        onTap: () =>
                                            widget.onRecentTap(place),
                                      ),
                                    ),
                                  ),
                                ),
                          const SizedBox(height: 16),
                          Text(
                            'Offers for you',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 128,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: state.offers.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                final PromoOffer offer = state.offers[index];
                                return PromoBanner(
                                  offer: offer,
                                  onTap: () => widget.onOfferTap(offer),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (tripReady)
                    SafeArea(
                      top: false,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              (isDark
                                      ? AppColors.darkSurface
                                      : AppColors.surface)
                                  .withValues(alpha: 0),
                              isDark
                                  ? AppColors.darkSurface
                                  : AppColors.surface,
                            ],
                          ),
                        ),
                        child: RxPrimaryButton(
                          label: _bookLabel(state),
                          onPressed: widget.onContinue,
                          icon: Icons.arrow_forward_rounded,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _bookLabel(HomeState state) {
    final String name = state.selectedFareEstimate?.vehicle.name ??
        state.selectedCategory?.name ??
        'Ride';
    final int? fare =
        state.selectedFareEstimate?.totalInr ?? state.estimatedFareInr;
    if (fare == null) return 'Book $name';
    return 'Book $name – ${AppConstants.currencySymbol}$fare';
  }
}

class _SavedPlacesActions extends StatelessWidget {
  const _SavedPlacesActions({
    required this.home,
    required this.work,
    required this.onSavedTap,
  });

  final SavedAddress? home;
  final SavedAddress? work;
  final ValueChanged<SavedAddress> onSavedTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickPlaceChip(
            icon: Icons.home_rounded,
            label: home == null ? 'Add Home' : 'Home',
            subtitle: home?.placeName ?? home?.address ?? 'Save home',
            accent: AppColors.primary,
            onTap: () {
              if (home != null) {
                onSavedTap(home!);
              } else {
                context.push(RoutePaths.savedPlaceForm);
              }
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickPlaceChip(
            icon: Icons.work_rounded,
            label: work == null ? 'Add Work' : 'Work',
            subtitle: work?.placeName ?? work?.address ?? 'Save work',
            accent: AppColors.secondary,
            onTap: () {
              if (work != null) {
                onSavedTap(work!);
              } else {
                context.push(RoutePaths.savedPlaceForm);
              }
            },
          ),
        ),
      ],
    );
  }
}

class _TripTimeline extends StatelessWidget {
  const _TripTimeline({
    required this.pickup,
    required this.destination,
    required this.stops,
    required this.onPickupTap,
    required this.onDestinationTap,
    required this.onSwap,
    required this.onAddStop,
    required this.onClearDestination,
  });

  final PlaceLocation? pickup;
  final PlaceLocation? destination;
  final List<PlaceLocation> stops;
  final VoidCallback onPickupTap;
  final VoidCallback onDestinationTap;
  final VoidCallback onSwap;
  final VoidCallback onAddStop;
  final VoidCallback onClearDestination;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.background,
            const Color(0xFFF6F1E8),
          ],
        ),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.75)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 6),
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF1C1A17),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFC4A574).withValues(alpha: 0.45),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 2,
                  height: 30 + (stops.length * 22.0),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFFC4A574),
                        const Color(0xFF1C1A17).withValues(alpha: 0.35),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: destination == null
                        ? AppColors.secondaryText
                        : AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                InkWell(
                  onTap: onPickupTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pickup',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: AppColors.secondaryText,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          Text(
                            pickup?.name ?? 'Set pickup',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                ...stops.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Stop ${entry.key + 1}: ${entry.value.name}',
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: onDestinationTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Destination',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: AppColors.secondaryText,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              Text(
                                destination?.name ?? 'Add destination',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: destination == null
                                          ? AppColors.secondaryText
                                          : AppColors.primaryText,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (destination != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Clear',
                            onPressed: onClearDestination,
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: 'Swap',
                onPressed: onSwap,
                icon: const Icon(Icons.swap_vert_rounded),
                color: AppColors.primary,
              ),
              TextButton(
                onPressed: onAddStop,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: AppColors.primary,
                ),
                child: const Text('Stop'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickPlaceChip extends StatelessWidget {
  const _QuickPlaceChip({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: Theme.of(context).colorScheme.surface,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryText.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: accent.withValues(alpha: 0.14),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerAcceptButton extends StatelessWidget {
  const _PartnerAcceptButton({
    required this.accepting,
    required this.onAccept,
  });

  final bool accepting;
  final VoidCallback? onAccept;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PartnerAvailabilityCubit, PartnerAvailabilityState>(
      builder: (context, partner) {
        if (partner.status == PartnerAvailabilityStatus.hidden) {
          return const SizedBox.shrink();
        }
        final bool canAccept = partner.showAcceptButton;
        final VoidCallback? onTap = canAccept && !accepting
            ? onAccept
            : partner.status == PartnerAvailabilityStatus.unavailable
                ? () => context.read<PartnerAvailabilityCubit>().refresh()
                : null;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Ink(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE4DDD2)),
                ),
                child: Row(
                  children: [
                    Icon(
                      canAccept
                          ? Icons.handshake_rounded
                          : partner.status == PartnerAvailabilityStatus.checking
                              ? Icons.hourglass_top_rounded
                              : Icons.refresh_rounded,
                      color: const Color(0xFF1C1A17),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        accepting ? 'Opening partner ride…' : partner.ctaLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: const Color(0xFF1C1A17),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    if (accepting)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF1C1A17),
                        ),
                      )
                    else
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Color(0xFF1C1A17),
                        size: 18,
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
}

class _ResumeRideButton extends StatelessWidget {
  const _ResumeRideButton({
    required this.onTap,
    this.status,
  });

  final VoidCallback onTap;
  final String? status;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1A17),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.directions_car_filled_rounded,
                color: Color(0xFFC4A574),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  status == null || status!.isEmpty
                      ? 'Resume active ride'
                      : 'Resume ride · $status',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
