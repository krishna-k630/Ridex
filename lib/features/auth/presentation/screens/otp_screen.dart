import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../services/storage/local_storage_service.dart';
import '../../../../shared/widgets/rx_app_bar.dart';
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../../shared/widgets/rx_otp_field.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../bloc/auth_bloc.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  String _otp = '';

  Future<void> _handleAuthenticated(AuthState state) async {
    if (state.user?.isProfileComplete != true) {
      context.go(RoutePaths.profileSetup);
      return;
    }

    final LocalStorageService storage = sl<LocalStorageService>();
    final bool locationAsked =
        storage.getBool(StorageKeys.locationPermissionAsked) ?? false;
    if (!locationAsked) {
      context.go(RoutePaths.locationPermission);
      return;
    }
    context.go(RoutePaths.home);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          previous.message != current.message,
      listener: (context, state) async {
        if (state.status == AuthStatus.authenticated ||
            state.status == AuthStatus.profileIncomplete) {
          await _handleAuthenticated(state);
        } else if (state.status == AuthStatus.failure &&
            state.message != null) {
          SnackbarUtils.show(context, message: state.message!, isError: true);
        } else if (state.status == AuthStatus.otpSent &&
            state.message != null) {
          SnackbarUtils.show(context, message: state.message!);
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: const RxAppBar(title: 'Verify OTP'),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enter verification code',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'We sent a 6-digit code to ${AppConstants.countryCode} ${state.mobileNumber}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const RxDemoBanner(
                    message:
                        'Demo OTP only: ${AppConstants.demoOtp}. This is not a real SMS OTP.',
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  RxOtpField(
                    onChanged: (value) => setState(() => _otp = value),
                    onCompleted: (value) {
                      setState(() => _otp = value);
                      context.read<AuthBloc>().add(AuthOtpSubmitted(value));
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Text(
                        state.resendSeconds > 0
                            ? 'Resend in ${state.resendSeconds}s'
                            : "Didn't receive the code?",
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: state.resendSeconds > 0 || state.isLoading
                            ? null
                            : () => context
                                .read<AuthBloc>()
                                .add(const AuthOtpResendRequested()),
                        child: const Text('Resend OTP'),
                      ),
                    ],
                  ),
                  const Spacer(),
                  RxPrimaryButton(
                    label: 'Verify & continue',
                    isLoading: state.isLoading,
                    enabled: _otp.length == AppConstants.otpLength,
                    onPressed: () =>
                        context.read<AuthBloc>().add(AuthOtpSubmitted(_otp)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
