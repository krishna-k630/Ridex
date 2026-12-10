import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../services/storage/local_storage_service.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/domain/usecases/check_auth_status_usecase.dart';
import '../../../auth/domain/usecases/get_current_user_usecase.dart';

enum SplashDestination {
  onboarding,
  login,
  profileSetup,
  locationPermission,
  home,
}

class SplashState extends Equatable {
  const SplashState({
    this.isReady = false,
    this.destination = SplashDestination.onboarding,
  });

  final bool isReady;
  final SplashDestination destination;

  @override
  List<Object?> get props => [isReady, destination];
}

class SplashCubit extends Cubit<SplashState> {
  SplashCubit({
    required LocalStorageService localStorage,
    required CheckAuthStatusUseCase checkAuthStatus,
    required GetCurrentUserUseCase getCurrentUser,
  })  : _localStorage = localStorage,
        _checkAuthStatus = checkAuthStatus,
        _getCurrentUser = getCurrentUser,
        super(const SplashState());

  final LocalStorageService _localStorage;
  final CheckAuthStatusUseCase _checkAuthStatus;
  final GetCurrentUserUseCase _getCurrentUser;

  Future<void> start() async {
    await Future<void>.delayed(AppConstants.splashDuration);

    try {
      final bool onboardingDone =
          _localStorage.getBool(StorageKeys.onboardingCompleted) ?? false;
      if (!onboardingDone) {
        emit(const SplashState(
          isReady: true,
          destination: SplashDestination.onboarding,
        ));
        return;
      }

      final bool loggedIn = await _checkAuthStatus(const NoParams());
      if (!loggedIn) {
        emit(const SplashState(
          isReady: true,
          destination: SplashDestination.login,
        ));
        return;
      }

      final UserEntity? user = await _getCurrentUser(const NoParams());
      if (user == null || !user.isProfileComplete) {
        emit(const SplashState(
          isReady: true,
          destination: SplashDestination.profileSetup,
        ));
        return;
      }

      final bool locationAsked =
          _localStorage.getBool(StorageKeys.locationPermissionAsked) ?? false;
      if (!locationAsked) {
        emit(const SplashState(
          isReady: true,
          destination: SplashDestination.locationPermission,
        ));
        return;
      }

      emit(const SplashState(
        isReady: true,
        destination: SplashDestination.home,
      ));
    } catch (_) {
      emit(const SplashState(
        isReady: true,
        destination: SplashDestination.login,
      ));
    }
  }
}
