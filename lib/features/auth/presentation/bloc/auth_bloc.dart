import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/check_auth_status_usecase.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/send_otp_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../domain/usecases/verify_otp_usecase.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required CheckAuthStatusUseCase checkAuthStatus,
    required GetCurrentUserUseCase getCurrentUser,
    required SendOtpUseCase sendOtp,
    required VerifyOtpUseCase verifyOtp,
    required UpdateProfileUseCase updateProfile,
    required AuthRepository authRepository,
  })  : _checkAuthStatus = checkAuthStatus,
        _getCurrentUser = getCurrentUser,
        _sendOtp = sendOtp,
        _verifyOtp = verifyOtp,
        _updateProfile = updateProfile,
        _authRepository = authRepository,
        super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthMobileSubmitted>(_onMobileSubmitted);
    on<AuthOtpSubmitted>(_onOtpSubmitted);
    on<AuthOtpResendRequested>(_onResendRequested);
    on<AuthResendTick>(_onResendTick);
    on<AuthProfileSubmitted>(_onProfileSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
  }

  final CheckAuthStatusUseCase _checkAuthStatus;
  final GetCurrentUserUseCase _getCurrentUser;
  final SendOtpUseCase _sendOtp;
  final VerifyOtpUseCase _verifyOtp;
  final UpdateProfileUseCase _updateProfile;
  final AuthRepository _authRepository;

  Timer? _resendTimer;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(state.copyWith(isLoading: true, clearMessage: true));
    try {
      final bool loggedIn = await _checkAuthStatus(const NoParams());
      if (!loggedIn) {
        emit(
          state.copyWith(
            status: AuthStatus.unauthenticated,
            isLoading: false,
            clearUser: true,
          ),
        );
        return;
      }

      final UserEntity? user = await _getCurrentUser(const NoParams());
      if (user == null) {
        emit(
          state.copyWith(
            status: AuthStatus.unauthenticated,
            isLoading: false,
            clearUser: true,
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          status: user.isProfileComplete
              ? AuthStatus.authenticated
              : AuthStatus.profileIncomplete,
          user: user,
          mobileNumber: user.mobileNumber,
          isLoading: false,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          message: failure.message,
          isLoading: false,
        ),
      );
    }
  }

  Future<void> _onMobileSubmitted(
    AuthMobileSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        isLoading: true,
        mobileNumber: event.mobileNumber,
        clearMessage: true,
      ),
    );
    try {
      await _sendOtp(SendOtpParams(mobileNumber: event.mobileNumber));
      emit(
        state.copyWith(
          status: AuthStatus.otpSent,
          isLoading: false,
          message: 'Demo OTP sent. Use ${AppConstants.demoOtp} to continue.',
          resendSeconds: AppConstants.otpResendSeconds,
        ),
      );
      _startResendCountdown();
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          message: failure.message,
          isLoading: false,
        ),
      );
    }
  }

  Future<void> _onOtpSubmitted(
    AuthOtpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearMessage: true));
    try {
      final UserEntity user = await _verifyOtp(
        VerifyOtpParams(
          mobileNumber: state.mobileNumber,
          otp: event.otp,
        ),
      );
      _resendTimer?.cancel();
      emit(
        state.copyWith(
          status: user.isProfileComplete
              ? AuthStatus.authenticated
              : AuthStatus.profileIncomplete,
          user: user,
          isLoading: false,
          resendSeconds: 0,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          message: failure.message,
          isLoading: false,
        ),
      );
    }
  }

  Future<void> _onResendRequested(
    AuthOtpResendRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.resendSeconds > 0 || state.mobileNumber.isEmpty) {
      return;
    }
    emit(state.copyWith(isLoading: true, clearMessage: true));
    try {
      await _sendOtp(SendOtpParams(mobileNumber: state.mobileNumber));
      emit(
        state.copyWith(
          status: AuthStatus.otpSent,
          isLoading: false,
          message: 'OTP resent. Demo code: ${AppConstants.demoOtp}',
          resendSeconds: AppConstants.otpResendSeconds,
        ),
      );
      _startResendCountdown();
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          message: failure.message,
          isLoading: false,
        ),
      );
    }
  }

  void _onResendTick(AuthResendTick event, Emitter<AuthState> emit) {
    final int next = state.resendSeconds - 1;
    if (next <= 0) {
      _resendTimer?.cancel();
      emit(state.copyWith(resendSeconds: 0));
      return;
    }
    emit(state.copyWith(resendSeconds: next));
  }

  Future<void> _onProfileSubmitted(
    AuthProfileSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearMessage: true));
    try {
      final UserEntity user = await _updateProfile(
        UpdateProfileParams(
          fullName: event.fullName,
          email: event.email,
        ),
      );
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          isLoading: false,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          message: failure.message,
          isLoading: false,
        ),
      );
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.logout();
    _resendTimer?.cancel();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) {
        add(const AuthResendTick());
      }
    });
  }

  @override
  Future<void> close() {
    _resendTimer?.cancel();
    return super.close();
  }
}
