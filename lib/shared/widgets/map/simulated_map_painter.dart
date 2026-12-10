import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/hyderabad_mock_data.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/home/domain/entities/nearby_vehicle.dart';
import '../../../features/home/domain/entities/vehicle_category.dart';
import '../../models/lat_lng.dart';
import '../../models/map_camera.dart';
import '../../models/place_location.dart';
import 'map_projection.dart';

class SimulatedMapPainter extends CustomPainter {
  SimulatedMapPainter({
    required this.camera,
    required this.isDark,
    required this.nearbyVehicles,
    required this.markerPulse,
    this.pickup,
    this.destination,
    this.stops = const [],
    this.route = const [],
    this.pinPosition,
  });

  final MapCamera camera;
  final bool isDark;
  final List<NearbyVehicle> nearbyVehicles;
  final double markerPulse;
  final PlaceLocation? pickup;
  final PlaceLocation? destination;
  final List<PlaceLocation> stops;
  final List<LatLng> route;
  final LatLng? pinPosition;

  static final List<(String, LatLng)> _labels = [
    ('SR Nagar', HyderabadMockData.srNagar.coordinates),
    ('Ameerpet', HyderabadMockData.ameerpet.coordinates),
    ('Madhapur', HyderabadMockData.madhapur.coordinates),
    ('Hitech City', HyderabadMockData.hitechCity.coordinates),
    ('Gachibowli', HyderabadMockData.gachibowli.coordinates),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final MapProjection projection =
        MapProjection(size: size, camera: camera);

    _drawBackground(canvas, size);
    _drawRoadGrid(canvas, size);
    _drawParks(canvas, projection);
    _drawAreaLabels(canvas, projection);
    if (route.length >= 2) {
      _drawRoute(canvas, projection);
    }
    for (final NearbyVehicle vehicle in nearbyVehicles) {
      _drawVehicle(canvas, projection, vehicle);
    }
    if (pickup != null) {
      _drawPlaceMarker(
        canvas,
        projection,
        pickup!.coordinates,
        AppColors.primary,
        'P',
      );
    }
    for (var i = 0; i < stops.length; i++) {
      _drawPlaceMarker(
        canvas,
        projection,
        stops[i].coordinates,
        AppColors.secondary,
        '${i + 1}',
      );
    }
    if (destination != null) {
      _drawPlaceMarker(
        canvas,
        projection,
        destination!.coordinates,
        AppColors.error,
        'D',
      );
    }
    if (pinPosition != null) {
      _drawDropPin(canvas, projection, pinPosition!);
    }
    _drawSimulatedBadge(canvas, size);
  }

  void _drawBackground(Canvas canvas, Size size) {
    final Color base =
        isDark ? const Color(0xFF1A1F2C) : const Color(0xFFE8EDF5);
    final Color accent =
        isDark ? const Color(0xFF222838) : const Color(0xFFDDE5F2);
    final Paint paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [base, accent],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
  }

  void _drawRoadGrid(Canvas canvas, Size size) {
    final Paint major = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.12)
          : Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final Paint minor = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.05)
          : const Color(0xFFB8C4D8).withValues(alpha: 0.55)
      ..strokeWidth = 1.6;

    for (double x = 0; x < size.width; x += 42) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), minor);
    }
    for (double y = 0; y < size.height; y += 42) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), minor);
    }

    // Arterial roads
    canvas.drawLine(
      Offset(size.width * 0.12, size.height * 0.18),
      Offset(size.width * 0.92, size.height * 0.42),
      major,
    );
    canvas.drawLine(
      Offset(size.width * 0.08, size.height * 0.72),
      Offset(size.width * 0.95, size.height * 0.58),
      major,
    );
    canvas.drawLine(
      Offset(size.width * 0.35, 0),
      Offset(size.width * 0.55, size.height),
      major,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.38),
      Offset(size.width, size.height * 0.48),
      major,
    );
  }

  void _drawParks(Canvas canvas, MapProjection projection) {
    final Paint park = Paint()
      ..color = isDark
          ? const Color(0xFF1E3A2F).withValues(alpha: 0.55)
          : const Color(0xFFC8E6C9).withValues(alpha: 0.55);
    final Offset a = projection.toOffset(const LatLng(17.447, 78.44));
    canvas.drawOval(Rect.fromCenter(center: a, width: 70, height: 45), park);
    final Offset b = projection.toOffset(const LatLng(17.438, 78.39));
    canvas.drawOval(Rect.fromCenter(center: b, width: 90, height: 55), park);
  }

  void _drawAreaLabels(Canvas canvas, MapProjection projection) {
    final TextStyle style = TextStyle(
      color: isDark
          ? Colors.white.withValues(alpha: 0.55)
          : AppColors.secondaryText.withValues(alpha: 0.85),
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
    );
    for (final (String name, LatLng point) in _labels) {
      final Offset o = projection.toOffset(point);
      if (!_visible(o, projection.size)) continue;
      final TextPainter tp = TextPainter(
        text: TextSpan(text: name, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }
  }

  void _drawRoute(Canvas canvas, MapProjection projection) {
    final Path path = Path();
    final Offset first = projection.toOffset(route.first);
    path.moveTo(first.dx, first.dy);
    for (var i = 1; i < route.length; i++) {
      final Offset p = projection.toOffset(route[i]);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawVehicle(
    Canvas canvas,
    MapProjection projection,
    NearbyVehicle vehicle,
  ) {
    final Offset o = projection.toOffset(vehicle.coordinates);
    if (!_visible(o, projection.size)) return;

    final Color color = switch (vehicle.type) {
      VehicleType.bike => AppColors.primary,
      VehicleType.auto => AppColors.secondary,
      VehicleType.miniCab => AppColors.success,
      VehicleType.sedan => const Color(0xFF2E90FA),
      VehicleType.suv => const Color(0xFF7A5AF8),
    };

    canvas.drawCircle(
      o,
      14 + markerPulse * 6,
      Paint()..color = color.withValues(alpha: 0.18),
    );

    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(vehicle.headingDegrees * math.pi / 180);
    final RRect body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-7, -10, 14, 20),
      const Radius.circular(4),
    );
    canvas.drawRRect(body, Paint()..color = color);
    canvas.drawCircle(
      const Offset(0, -6),
      2.5,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.restore();
  }

  void _drawPlaceMarker(
    Canvas canvas,
    MapProjection projection,
    LatLng point,
    Color color,
    String label,
  ) {
    final Offset o = projection.toOffset(point);
    canvas.drawCircle(o, 18, Paint()..color = color.withValues(alpha: 0.2));
    canvas.drawCircle(o, 12, Paint()..color = color);
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawDropPin(Canvas canvas, MapProjection projection, LatLng point) {
    final Offset o = projection.toOffset(point);
    final Path pin = Path()
      ..moveTo(o.dx, o.dy)
      ..cubicTo(o.dx - 16, o.dy - 22, o.dx - 18, o.dy - 42, o.dx, o.dy - 48)
      ..cubicTo(o.dx + 18, o.dy - 42, o.dx + 16, o.dy - 22, o.dx, o.dy)
      ..close();
    canvas.drawPath(pin, Paint()..color = AppColors.primary);
    canvas.drawCircle(
      Offset(o.dx, o.dy - 34),
      7,
      Paint()..color = Colors.white,
    );
  }

  void _drawSimulatedBadge(Canvas canvas, Size size) {
    const String text = 'SIMULATED MAP · HYDERABAD';
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: isDark ? Colors.white70 : AppColors.primaryText,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final RRect bg = RRect.fromRectAndRadius(
      Rect.fromLTWH(12, 12, tp.width + 20, 26),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      bg,
      Paint()
        ..color = (isDark ? AppColors.darkSurface : Colors.white)
            .withValues(alpha: 0.92),
    );
    canvas.drawRRect(
      bg,
      Paint()
        ..color = AppColors.secondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    tp.paint(canvas, const Offset(22, 18));
  }

  bool _visible(Offset o, Size size) {
    return o.dx > -40 &&
        o.dy > -40 &&
        o.dx < size.width + 40 &&
        o.dy < size.height + 40;
  }

  @override
  bool shouldRepaint(covariant SimulatedMapPainter oldDelegate) {
    return oldDelegate.camera != camera ||
        oldDelegate.isDark != isDark ||
        oldDelegate.markerPulse != markerPulse ||
        oldDelegate.pickup != pickup ||
        oldDelegate.destination != destination ||
        oldDelegate.pinPosition != pinPosition ||
        oldDelegate.nearbyVehicles != nearbyVehicles ||
        oldDelegate.route != route ||
        oldDelegate.stops != stops;
  }
}
