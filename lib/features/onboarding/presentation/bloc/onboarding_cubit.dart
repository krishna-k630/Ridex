import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../services/storage/local_storage_service.dart';
import '../../domain/entities/onboarding_page.dart';

class OnboardingCubit extends Cubit<int> {
  OnboardingCubit(this._localStorage) : super(0);

  final LocalStorageService _localStorage;

  static const List<OnboardingPage> pages = [
    OnboardingPage(
      title: 'Book rides in seconds',
      description:
          'Choose Bike, Auto, or Cab and get transparent fares across Hyderabad.',
      icon: Icons.flash_on_rounded,
      accent: AppColors.primary,
    ),
    OnboardingPage(
      title: 'Track every trip live',
      description:
          'Follow your captain on the map with clear ETAs and ride status updates.',
      icon: Icons.map_rounded,
      accent: AppColors.secondary,
    ),
    OnboardingPage(
      title: 'Pay your way, safely',
      description:
          'Wallet, UPI, or cash — with SOS tools and trip sharing built in.',
      icon: Icons.shield_moon_rounded,
      accent: AppColors.success,
    ),
  ];

  void setPage(int index) => emit(index);

  void next() {
    if (state < pages.length - 1) {
      emit(state + 1);
    }
  }

  bool get isLastPage => state == pages.length - 1;

  Future<void> complete() async {
    await _localStorage.setBool(StorageKeys.onboardingCompleted, true);
  }
}
