import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/rx_brand_mark.dart';
import '../../../../shared/widgets/rx_demo_banner.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/rx_text_field.dart';
import '../bloc/auth_bloc.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _mobileController = TextEditingController();

  @override
  void dispose() {
    _mobileController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    context.read<AuthBloc>().add(
          AuthMobileSubmitted(_mobileController.text.trim()),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          previous.message != current.message,
      listener: (context, state) {
        if (state.status == AuthStatus.otpSent) {
          if (state.message != null) {
            SnackbarUtils.show(context, message: state.message!);
          }
          context.push(RoutePaths.otp);
        } else if (state.status == AuthStatus.failure &&
            state.message != null) {
          SnackbarUtils.show(context, message: state.message!, isError: true);
        }
      },
      builder: (context, state) {
        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.xl),
                    const RxBrandMark(size: 64, showWordmark: true),
                    const SizedBox(height: AppSpacing.huge),
                    Text(
                      'Welcome to RideX',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Enter your mobile number to continue. We use OTP login for India (+91).',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const RxDemoBanner(
                      message:
                          'Demo-only auth. No real SMS is sent. OTP: ${AppConstants.demoOtp}',
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    RxTextField(
                      controller: _mobileController,
                      label: 'Mobile number',
                      hint: '10-digit mobile number',
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      maxLength: AppConstants.mobileNumberLength,
                      validator: Validators.mobileNumber,
                      onChanged: (_) => setState(() {}),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      prefix: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppConstants.countryCode,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            width: 1,
                            height: 22,
                            color: AppColors.border,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    RxPrimaryButton(
                      label: 'Send OTP',
                      isLoading: state.isLoading,
                      onPressed: _submit,
                      icon: Icons.sms_outlined,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'By continuing, you agree to RideX Terms & Privacy Policy.',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
