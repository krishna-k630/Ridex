import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/vehicles/vehicle_illustration.dart';
import '../../domain/entities/vehicle_category.dart';

class VehicleCategoryCard extends StatelessWidget {
  const VehicleCategoryCard({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final VehicleCategory category;
  final bool selected;
  final VoidCallback onTap;

  Color get _accent => switch (category.type) {
        VehicleType.bike => AppColors.primary,
        VehicleType.auto => AppColors.secondary,
        VehicleType.miniCab => AppColors.success,
        VehicleType.sedan => const Color(0xFF2E90FA),
        VehicleType.suv => const Color(0xFF7A5AF8),
      };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 118,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: selected
                ? _accent.withValues(alpha: 0.12)
                : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? _accent : AppColors.border,
              width: selected ? 1.8 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: _accent.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  VehicleIllustration(type: category.type, size: 42),
                  const Spacer(),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 18, color: _accent),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                category.name,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                '~${category.etaMinutes} min · demo',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const Spacer(),
              Text(
                'From ${AppConstants.currencySymbol}${category.startingFareInr}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: _accent,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
