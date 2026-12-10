import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/rx_secondary_button.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';

class SafetyCentreScreen extends StatelessWidget {
  const SafetyCentreScreen({super.key, required this.ride});

  final ActiveRide ride;

  Future<void> _shareRide(BuildContext context) async {
    final String text = '''
RideX trip details (demo share — not a live tracking link)
Ride ID: ${ride.id}
Pickup: ${ride.pickup.name}
Destination: ${ride.destination.name}
Captain: ${ride.driver?.name ?? '—'}
Vehicle: ${ride.driver?.vehicleModel ?? '—'} (${ride.driver?.registrationNumber ?? '—'})
OTP: ${ride.driver?.rideOtp ?? '—'}
''';
    await SharePlus.instance.share(ShareParams(text: text.trim()));
    if (context.mounted) {
      SnackbarUtils.show(
        context,
        message: 'Shared ride summary. Live tracking links need backend.',
      );
    }
  }

  Future<void> _confirmEmergency(BuildContext context) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Emergency call'),
        content: const Text(
          'This opens your phone dialer for local emergency services. '
          'RideX does not send an in-app emergency alert until the backend is integrated.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Call 112'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final Uri tel = Uri.parse('tel:112');
    if (await canLaunchUrl(tel)) {
      await launchUrl(tel);
    } else if (context.mounted) {
      SnackbarUtils.show(context, message: 'Unable to open dialer');
    }
  }

  @override
  Widget build(BuildContext context) {
    final driver = ride.driver;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety centre'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const RxDemoBanner(
            message:
                'Safety tools are ready for demo. Emergency alerts and live tracking links require backend integration.',
          ),
          const SizedBox(height: 16),
          Text(
            'Ride information',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          _card(
            context,
            children: [
              _line(context, 'Ride ID', ride.id),
              _line(context, 'Pickup', ride.pickup.name),
              _line(context, 'Drop', ride.destination.name),
              _line(context, 'Vehicle', ride.vehicle.name),
              _line(context, 'Fare est.', '₹${ride.fare.totalInr}'),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Captain & vehicle',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          _card(
            context,
            children: [
              _line(context, 'Captain', driver?.name ?? '—'),
              _line(context, 'Rating', driver?.rating.toStringAsFixed(2) ?? '—'),
              _line(context, 'Model', driver?.vehicleModel ?? '—'),
              _line(context, 'Number', driver?.registrationNumber ?? '—'),
              _line(context, 'OTP', driver?.rideOtp ?? '—'),
            ],
          ),
          const SizedBox(height: 20),
          RxPrimaryButton(
            label: 'Share ride details',
            onPressed: () => _shareRide(context),
          ),
          const SizedBox(height: 10),
          RxSecondaryButton(
            label: 'Emergency call (confirm)',
            onPressed: () => _confirmEmergency(context),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              SnackbarUtils.show(
                context,
                message:
                    'Report an issue is prepared for Phase 5 support backend.',
              );
            },
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Report an issue'),
          ),
          const SizedBox(height: 10),
          Text(
            'Emergency contacts',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(
              backgroundColor: AppColors.primaryLight,
              child: Icon(Icons.person_outline, color: AppColors.primary),
            ),
            title: const Text('Add emergency contact'),
            subtitle: const Text('Stored on-device later via backend profile'),
            onTap: () {
              SnackbarUtils.show(
                context,
                message: 'Emergency contacts sync requires backend profile APIs.',
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, {required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }

  Widget _line(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.secondaryText,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
