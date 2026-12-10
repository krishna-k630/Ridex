import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/home/domain/entities/nearby_vehicle.dart';
import '../../models/lat_lng.dart';
import '../../models/map_camera.dart';
import '../../models/place_location.dart';
import 'map_projection.dart';
import 'simulated_map_painter.dart';

/// Professional simulated Hyderabad map for demos without Google Maps keys.
/// Architecture is ready to swap for GoogleMap when credentials are approved.
class SimulatedMapView extends StatefulWidget {
  const SimulatedMapView({
    super.key,
    required this.camera,
    required this.onCameraChanged,
    this.nearbyVehicles = const [],
    this.pickup,
    this.destination,
    this.stops = const [],
    this.route = const [],
    this.pinPosition,
    this.onMapTap,
    this.onRecenter,
    this.interactive = true,
    this.showRecenterButton = true,
  });

  final MapCamera camera;
  final ValueChanged<MapCamera> onCameraChanged;
  final List<NearbyVehicle> nearbyVehicles;
  final PlaceLocation? pickup;
  final PlaceLocation? destination;
  final List<PlaceLocation> stops;
  final List<LatLng> route;
  final LatLng? pinPosition;
  final ValueChanged<LatLng>? onMapTap;
  final VoidCallback? onRecenter;
  final bool interactive;
  final bool showRecenterButton;

  @override
  State<SimulatedMapView> createState() => _SimulatedMapViewState();
}

class _SimulatedMapViewState extends State<SimulatedMapView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Offset? _lastFocal;
  double _baseZoom = 14;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _lastFocal = details.localFocalPoint;
    _baseZoom = widget.camera.zoom;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details, Size size) {
    if (!widget.interactive) return;
    final MapProjection projection =
        MapProjection(size: size, camera: widget.camera);

    LatLng center = widget.camera.center;
    if (_lastFocal != null) {
      final LatLng before = projection.toLatLng(_lastFocal!);
      final LatLng after = projection.toLatLng(details.localFocalPoint);
      center = LatLng(
        center.latitude + (before.latitude - after.latitude),
        center.longitude + (before.longitude - after.longitude),
      );
    }
    _lastFocal = details.localFocalPoint;

    final double zoom =
        (_baseZoom + (details.scale - 1) * 2).clamp(11.5, 17.0);
    widget.onCameraChanged(MapCamera(center: center, zoom: zoom));
  }

  void _handleTap(TapUpDetails details, Size size) {
    if (widget.onMapTap == null) return;
    final MapProjection projection =
        MapProjection(size: size, camera: widget.camera);
    widget.onMapTap!(projection.toLatLng(details.localPosition));
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          children: [
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) {
                return GestureDetector(
                  onScaleStart: _handleScaleStart,
                  onScaleUpdate: (d) => _handleScaleUpdate(d, size),
                  onTapUp: (d) => _handleTap(d, size),
                  child: CustomPaint(
                    size: size,
                    painter: SimulatedMapPainter(
                      camera: widget.camera,
                      isDark: isDark,
                      nearbyVehicles: widget.nearbyVehicles,
                      markerPulse: _pulseController.value,
                      pickup: widget.pickup,
                      destination: widget.destination,
                      stops: widget.stops,
                      route: widget.route,
                      pinPosition: widget.pinPosition,
                    ),
                  ),
                );
              },
            ),
            if (widget.showRecenterButton)
              Positioned(
                right: AppSpacing.lg,
                bottom: AppSpacing.lg,
                child: Material(
                  color: isDark ? AppColors.darkSurface : AppColors.surface,
                  elevation: 0,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: widget.onRecenter,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: AppShadows.soft,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(
                        Icons.my_location_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
