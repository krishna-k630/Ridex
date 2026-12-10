import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/rx_secondary_button.dart';
import '../../domain/entities/onboarding_page.dart';
import '../bloc/onboarding_cubit.dart';
import '../widgets/onboarding_page_view.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish(OnboardingCubit cubit) async {
    await cubit.complete();
    if (!mounted) return;
    context.go(RoutePaths.login);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OnboardingCubit>(),
      child: BlocBuilder<OnboardingCubit, int>(
        builder: (context, index) {
          final cubit = context.read<OnboardingCubit>();
          final OnboardingPage page = OnboardingCubit.pages[index];

          return Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxl,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                  AppSpacing.xxl,
                ),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => _finish(cubit),
                        child: const Text('Skip'),
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: OnboardingCubit.pages.length,
                        onPageChanged: cubit.setPage,
                        itemBuilder: (context, i) {
                          return OnboardingPageView(
                            page: OnboardingCubit.pages[i],
                          );
                        },
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        OnboardingCubit.pages.length,
                        (dot) {
                          final bool active = dot == index;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 8,
                            width: active ? 24 : 8,
                            decoration: BoxDecoration(
                              color: active
                                  ? page.accent
                                  : AppColors.border,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    if (cubit.isLastPage)
                      RxPrimaryButton(
                        label: 'Get started',
                        onPressed: () => _finish(cubit),
                      )
                    else ...[
                      RxPrimaryButton(
                        label: 'Continue',
                        onPressed: () {
                          cubit.next();
                          _controller.nextPage(
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeOutCubic,
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      RxSecondaryButton(
                        label: 'Skip for now',
                        onPressed: () => _finish(cubit),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
