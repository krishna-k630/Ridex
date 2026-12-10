import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../domain/entities/cancellation_reason.dart';

Future<CancellationReason?> showCancellationReasonSheet(
  BuildContext context,
) {
  CancellationReason selected = CancellationReason.changedPlan;

  return showModalBottomSheet<CancellationReason>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cancel ride?',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tell us why you’re cancelling. You’ll return to Home.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.secondaryText,
                        ),
                  ),
                  const SizedBox(height: 8),
                  RadioGroup<CancellationReason>(
                    groupValue: selected,
                    onChanged: (value) {
                      if (value == null) return;
                      setModalState(() => selected = value);
                    },
                    child: Column(
                      children: CancellationReason.values
                          .map(
                            (reason) => RadioListTile<CancellationReason>(
                              value: reason,
                              activeColor: AppColors.primary,
                              title: Text(reason.label),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  RxPrimaryButton(
                    label: 'Confirm cancellation',
                    onPressed: () => Navigator.of(context).pop(selected),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Keep ride'),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
