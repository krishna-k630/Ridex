import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/rx_empty_state.dart';

class MyRidesPlaceholderScreen extends StatelessWidget {
  const MyRidesPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Rides')),
      body: const RxEmptyState(
        icon: Icons.route_outlined,
        title: 'No rides yet',
        message:
            'Completed and cancelled trips will appear here in Phase 5. Book a ride from Home once Phase 3 is ready.',
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            'Ride history arrives in Phase 5',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.secondaryText,
                ),
          ),
        ),
      ),
    );
  }
}
