import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/rx_app_bar.dart';
import '../../../../shared/widgets/rx_empty_state.dart';

class NotificationsPlaceholderScreen extends StatelessWidget {
  const NotificationsPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: RxAppBar(title: 'Notifications'),
      body: RxEmptyState(
        icon: Icons.notifications_none_rounded,
        title: 'You are all caught up',
        message:
            'Ride alerts and offers will show here. Firebase Cloud Messaging arrives in a later phase.',
      ),
    );
  }
}
