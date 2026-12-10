import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../services/location/google_places_service.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../../../shared/widgets/rx_app_bar.dart';
import '../../../../shared/widgets/rx_empty_state.dart';
import '../../../../shared/widgets/rx_loading_indicator.dart';
import '../../../home/presentation/bloc/home_bloc.dart';
import '../../../saved_places/domain/entities/saved_address.dart';
import '../bloc/location_search_bloc.dart';

class LocationSearchScreen extends StatefulWidget {
  const LocationSearchScreen({
    super.key,
    required this.mode,
  });

  final LocationSelectionMode mode;

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  late final TextEditingController _controller;
  late final LocationSearchBloc _bloc;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _bloc = sl<LocationSearchBloc>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final LatLng? bias =
          context.readHomeBlocOrNull()?.state.currentLocation?.coordinates ??
              context.readHomeBlocOrNull()?.state.pickup?.coordinates;
      _bloc.add(LocationSearchStarted(mode: widget.mode, bias: bias));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _bloc.close();
    super.dispose();
  }

  String get _title => switch (widget.mode) {
        LocationSelectionMode.pickup => 'Select pickup',
        LocationSelectionMode.destination => 'Select destination',
        LocationSelectionMode.stop => 'Add a stop',
        LocationSelectionMode.savedPlace => 'Choose place',
      };

  Future<void> _openMapPicker() async {
    final Object? result = await context.push(
      RoutePaths.mapPicker,
      extra: widget.mode,
    );
    if (!mounted || result is! PlaceLocation) return;
    context.pop(result);
  }

  void _returnPlace(PlaceLocation place) {
    context.pop(place);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: BlocConsumer<LocationSearchBloc, LocationSearchState>(
        listenWhen: (p, c) => p.selected != c.selected && c.selected != null,
        listener: (context, state) {
          _returnPlace(state.selected!);
        },
        builder: (context, state) {
          return Scaffold(
            appBar: RxAppBar(title: _title),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xxl,
                    AppSpacing.md,
                    AppSpacing.xxl,
                    AppSpacing.sm,
                  ),
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    onChanged: (value) => context
                        .read<LocationSearchBloc>()
                        .add(LocationSearchQueryChanged(value)),
                    decoration: InputDecoration(
                      hintText: 'Search area, landmark, or address',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: state.query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _controller.clear();
                                context
                                    .read<LocationSearchBloc>()
                                    .add(const LocationSearchQueryChanged(''));
                              },
                            ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Row(
                    children: [
                      if (widget.mode == LocationSelectionMode.pickup)
                        TextButton.icon(
                          onPressed: () => context
                              .read<LocationSearchBloc>()
                              .add(const LocationSearchUseCurrentRequested()),
                          icon: const Icon(Icons.my_location_rounded, size: 18),
                          label: const Text('Use current location'),
                        ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _openMapPicker,
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Select on map'),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _buildBody(context, state)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, LocationSearchState state) {
    if (state.status == LocationSearchStatus.resolving) {
      return const RxLoadingIndicator(message: 'Getting place details…');
    }

    if (state.status == LocationSearchStatus.loading &&
        state.query.trim().isNotEmpty &&
        state.suggestions.isEmpty) {
      return const RxLoadingIndicator(message: 'Searching places…');
    }

    if (state.status == LocationSearchStatus.failure &&
        state.query.trim().isNotEmpty) {
      return RxEmptyState(
        title: 'Search unavailable',
        message: state.message ?? 'Check your connection and try again',
        icon: Icons.error_outline,
        actionLabel: 'Retry',
        onAction: () => context
            .read<LocationSearchBloc>()
            .add(LocationSearchQueryChanged(state.query)),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.sm,
        AppSpacing.xxl,
        AppSpacing.xxxl,
      ),
      children: [
        if (state.savedAddresses.isNotEmpty && state.query.isEmpty) ...[
          Text(
            'Saved addresses',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          ...state.savedAddresses.map(
            (SavedAddress address) => _PlaceTile(
              title: address.label,
              subtitle: address.address,
              icon: switch (address.type) {
                SavedAddressType.home => Icons.home_rounded,
                SavedAddressType.work => Icons.work_rounded,
                SavedAddressType.other => Icons.bookmark_rounded,
              },
              onTap: () => context.read<LocationSearchBloc>().add(
                    LocationSearchPlaceSelected(address.toPlaceLocation()),
                  ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (state.recentSearches.isNotEmpty && state.query.isEmpty) ...[
          Text(
            'Recent searches',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          ...state.recentSearches.map(
            (PlaceLocation place) => _PlaceTile(
              title: place.name,
              subtitle: place.address,
              icon: Icons.history,
              onTap: () => context
                  .read<LocationSearchBloc>()
                  .add(LocationSearchPlaceSelected(place)),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (state.query.trim().isEmpty &&
            state.savedAddresses.isEmpty &&
            state.recentSearches.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: RxEmptyState(
              title: 'Where are you headed?',
              message:
                  'Search for streets, landmarks, offices, hospitals, or stations across India.',
              icon: Icons.travel_explore_rounded,
            ),
          )
        else if (state.query.trim().isNotEmpty) ...[
          Text(
            'Suggestions',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (state.suggestions.isEmpty &&
              state.status == LocationSearchStatus.ready)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: RxEmptyState(
                title: 'No places found',
                message: 'Try a nearby landmark, street, or building name',
                icon: Icons.place_outlined,
              ),
            )
          else
            ...state.suggestions.map(
              (PlaceSuggestion suggestion) => _PlaceTile(
                title: suggestion.primaryText,
                subtitle: suggestion.secondaryText,
                icon: Icons.place_outlined,
                onTap: () => context.read<LocationSearchBloc>().add(
                      LocationSearchSuggestionSelected(suggestion.placeId),
                    ),
              ),
            ),
        ],
      ],
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: AppColors.primaryLight,
        child: Icon(icon, color: AppColors.primary, size: 18),
      ),
      title: Text(title),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: onTap,
    );
  }
}

extension _HomeBlocX on BuildContext {
  HomeBloc? readHomeBlocOrNull() {
    try {
      return read<HomeBloc>();
    } catch (_) {
      return null;
    }
  }
}
