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
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/rx_secondary_button.dart';

class NotificationPermissionScreen extends StatefulWidget {
  const NotificationPermissionScreen({super.key});

  @override
  State<NotificationPermissionScreen> createState() =>
      _NotificationPermissionScreenState();
}

class _NotificationPermissionScreenState
    extends State<NotificationPermissionScreen> {
  bool _loading = false;

  Future<void> _markAskedAndGoHome() async {
    await sl<LocalStorageService>()
        .setBool(StorageKeys.notificationPermissionAsked, true);
    if (!mounted) return;
    context.go(RoutePaths.home);
  }

  Future<void> _requestPermission() async {
    setState(() => _loading = true);
    final PermissionStatus status = await Permission.notification.request();
    setState(() => _loading = false);

    if (!mounted) return;

    if (status.isGranted) {
      SnackbarUtils.success(context, 'Notifications enabled');
    } else {
      SnackbarUtils.show(
        context,
        message: 'You can turn on ride alerts later from settings.',
      );
    }
    await _markAskedAndGoHome();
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
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  size: 56,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxxl),
              Text(
                'Stay updated',
                style: Theme.of(context).textTheme.displaySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Get alerts when your captain is assigned, arriving, or when offers go live. Firebase Cloud Messaging will power this later.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.secondaryText,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              const RxDemoBanner(
                message:
                    'Permission request only for now. Push delivery is not wired yet.',
              ),
              const Spacer(),
              RxPrimaryButton(
                label: 'Allow notifications',
                isLoading: _loading,
                onPressed: _requestPermission,
                icon: Icons.notifications_outlined,
              ),
              const SizedBox(height: AppSpacing.md),
              RxSecondaryButton(
                label: 'Skip for now',
                onPressed: _markAskedAndGoHome,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
