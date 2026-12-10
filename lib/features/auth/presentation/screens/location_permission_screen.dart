import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../services/storage/local_storage_service.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/rx_secondary_button.dart';

class LocationPermissionScreen extends StatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  State<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends State<LocationPermissionScreen> {
  bool _loading = false;

  Future<void> _markAsked() async {
    await sl<LocalStorageService>()
        .setBool(StorageKeys.locationPermissionAsked, true);
  }

  Future<void> _continueToNotifications() async {
    await _markAsked();
    if (!mounted) return;
    context.go(RoutePaths.notificationPermission);
  }

  Future<void> _requestPermission() async {
    setState(() => _loading = true);
    final PermissionStatus status = await Permission.locationWhenInUse.request();
    setState(() => _loading = false);

    if (!mounted) return;

    if (status.isGranted || status.isLimited) {
      SnackbarUtils.success(context, 'Location access enabled');
      await _continueToNotifications();
      return;
    }

    if (status.isPermanentlyDenied) {
      SnackbarUtils.show(
        context,
        message: 'Enable location from settings for accurate pickups.',
        isError: true,
      );
      await openAppSettings();
      return;
    }

    SnackbarUtils.show(
      context,
      message: 'You can enable location later from settings.',
    );
    await _continueToNotifications();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 120,
                height: 120,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.my_location_rounded,
                  size: 56,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxxl),
              Text(
                'Enable location',
                style: Theme.of(context).textTheme.displaySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'RideX uses your location to show nearby captains, set pickup points, and track trips in Hyderabad.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.secondaryText,
                    ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              RxPrimaryButton(
                label: 'Allow location access',
                isLoading: _loading,
                onPressed: _requestPermission,
                icon: Icons.location_on_outlined,
              ),
              const SizedBox(height: AppSpacing.md),
              RxSecondaryButton(
                label: 'Not now',
                onPressed: _continueToNotifications,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
