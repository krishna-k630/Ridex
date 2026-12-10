import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/home/domain/entities/vehicle_category.dart';

/// Premium vector vehicle art (no paid asset CDN required).
class VehicleIllustration extends StatelessWidget {
  const VehicleIllustration({
    super.key,
    required this.type,
    this.size = 64,
  });

  final VehicleType type;
  final double size;

  Color get _accent => switch (type) {
        VehicleType.bike => AppColors.primary,
        VehicleType.auto => AppColors.secondary,
        VehicleType.miniCab => AppColors.success,
        VehicleType.sedan => const Color(0xFF2E90FA),
        VehicleType.suv => const Color(0xFF7A5AF8),
      };

  IconData get _icon => switch (type) {
        VehicleType.bike => Icons.two_wheeler_rounded,
        VehicleType.auto => Icons.electric_rickshaw_rounded,
        VehicleType.miniCab => Icons.directions_car_filled_rounded,
        VehicleType.sedan => Icons.airport_shuttle_rounded,
        VehicleType.suv => Icons.directions_car_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _accent.withValues(alpha: 0.18),
            _accent.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _accent.withValues(alpha: 0.22)),
      ),
      child: Icon(_icon, size: size * 0.48, color: _accent),
    );
  }
}
