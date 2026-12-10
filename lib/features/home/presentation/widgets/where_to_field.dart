import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/place_location.dart';

class WhereToField extends StatefulWidget {
  const WhereToField({
    super.key,
    required this.onTap,
    this.destination,
  });

  final VoidCallback onTap;
  final PlaceLocation? destination;

  @override
  State<WhereToField> createState() => _WhereToFieldState();
}

class _WhereToFieldState extends State<WhereToField> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool hasDestination = widget.destination != null;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(14, 15, 14, 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: hasDestination
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFFBF6),
                      Color(0xFFF6F1E8),
                    ],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.surface,
                      AppColors.background,
                    ],
                  ),
            border: Border.all(
              color: hasDestination
                  ? const Color(0xFFC4A574).withValues(alpha: 0.55)
                  : AppColors.border.withValues(alpha: 0.9),
              width: hasDestination ? 1.4 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryText.withValues(alpha: 0.06),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: hasDestination
                      ? const Color(0xFF1C1A17)
                      : const Color(0xFFF3EDE3),
                ),
                child: Icon(
                  hasDestination ? Icons.flag_rounded : Icons.search_rounded,
                  color: hasDestination
                      ? const Color(0xFFC4A574)
                      : const Color(0xFF1C1A17),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDestination
                          ? widget.destination!.name
                          : 'Where to?',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            height: 1.1,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hasDestination
                          ? widget.destination!.address
                          : 'Landmark, area, or full address',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.secondaryText,
                            fontWeight: FontWeight.w500,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1A17),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1C1A17).withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
