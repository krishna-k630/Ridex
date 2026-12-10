import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'rx_primary_button.dart';
import 'rx_secondary_button.dart';

class RxErrorState extends StatelessWidget {
  const RxErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.onSecondary,
    this.secondaryLabel,
  });

  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onSecondary;
  final String? secondaryLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline, color: AppColors.error, size: 32),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Something went wrong',
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.xxl),
            RxPrimaryButton(label: 'Try again', onPressed: onRetry),
          ],
          if (onSecondary != null && secondaryLabel != null) ...[
            const SizedBox(height: AppSpacing.md),
            RxSecondaryButton(label: secondaryLabel!, onPressed: onSecondary),
          ],
        ],
      ),
    );
  }
}
