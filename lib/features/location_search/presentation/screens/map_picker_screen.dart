import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../../../shared/widgets/map/ridex_map_view.dart';
import '../../../../shared/widgets/rx_app_bar.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../bloc/location_search_bloc.dart';
import '../cubit/map_picker_cubit.dart';

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({
    super.key,
    required this.mode,
    this.initial,
  });

  final LocationSelectionMode mode;
  final LatLng? initial;

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late final MapPickerCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<MapPickerCubit>()..start(initial: widget.initial);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  String get _title => switch (widget.mode) {
        LocationSelectionMode.pickup => 'Confirm pickup',
        LocationSelectionMode.destination => 'Confirm destination',
        LocationSelectionMode.stop => 'Confirm stop',
        LocationSelectionMode.savedPlace => 'Confirm place',
      };

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: RxAppBar(title: _title),
        body: BlocBuilder<MapPickerCubit, MapPickerState>(
          builder: (context, state) {
            return Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      RidexMapView(
                        camera: state.camera,
                        centerPinMode: true,
                        myLocationEnabled: true,
                        fitRoute: false,
                        showRecenterButton: true,
                        onCameraChanged: (camera) =>
                            context.read<MapPickerCubit>().onCameraMoved(camera),
                        onCameraIdle: () =>
                            context.read<MapPickerCubit>().onCameraIdle(),
                        onRecenter: () => context
                            .read<MapPickerCubit>()
                            .start(initial: widget.initial),
                      ),
                      if (state.status == MapPickerStatus.initial ||
                          (state.status == MapPickerStatus.failure &&
                              state.center == null))
                        const ColoredBox(
                          color: Colors.white70,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Material(
                    elevation: 12,
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xxl,
                        AppSpacing.xl,
                        AppSpacing.xxl,
                        AppSpacing.xxl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.place_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      state.resolved?.name ??
                                          (state.status ==
                                                  MapPickerStatus.resolving
                                              ? 'Finding address…'
                                              : 'Move the map to adjust'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      state.resolved?.address ??
                                          state.message ??
                                          'Drop the pin on your exact spot',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.secondaryText,
                                          ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              if (state.status == MapPickerStatus.resolving)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          RxPrimaryButton(
                            label: 'Confirm location',
                            isLoading:
                                state.status == MapPickerStatus.resolving,
                            enabled: state.resolved != null &&
                                state.status != MapPickerStatus.resolving,
                            onPressed: () {
                              final PlaceLocation? place = state.resolved;
                              if (place != null) {
                                context.pop(place);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
