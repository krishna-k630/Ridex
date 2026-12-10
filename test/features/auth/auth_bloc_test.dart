import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ridex_customer/core/constants/app_constants.dart';
import 'package:ridex_customer/core/usecases/usecase.dart';
import 'package:ridex_customer/features/auth/domain/entities/user_entity.dart';
import 'package:ridex_customer/features/auth/domain/repositories/auth_repository.dart';
import 'package:ridex_customer/features/auth/domain/usecases/check_auth_status_usecase.dart';
import 'package:ridex_customer/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:ridex_customer/features/auth/domain/usecases/send_otp_usecase.dart';
import 'package:ridex_customer/features/auth/domain/usecases/update_profile_usecase.dart';
import 'package:ridex_customer/features/auth/domain/usecases/verify_otp_usecase.dart';
import 'package:ridex_customer/features/auth/presentation/bloc/auth_bloc.dart';

class _MockCheckAuthStatus extends Mock implements CheckAuthStatusUseCase {}

class _MockGetCurrentUser extends Mock implements GetCurrentUserUseCase {}

class _MockSendOtp extends Mock implements SendOtpUseCase {}

class _MockVerifyOtp extends Mock implements VerifyOtpUseCase {}

class _MockUpdateProfile extends Mock implements UpdateProfileUseCase {}

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockCheckAuthStatus checkAuthStatus;
  late _MockGetCurrentUser getCurrentUser;
  late _MockSendOtp sendOtp;
  late _MockVerifyOtp verifyOtp;
  late _MockUpdateProfile updateProfile;
  late _MockAuthRepository authRepository;

  const user = UserEntity(
    id: 'usr_3210',
    mobileNumber: '9876543210',
    fullName: '',
    isProfileComplete: false,
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const SendOtpParams(mobileNumber: '9876543210'));
    registerFallbackValue(
      const VerifyOtpParams(mobileNumber: '9876543210', otp: '123456'),
    );
    registerFallbackValue(const UpdateProfileParams(fullName: 'Test'));
  });

  setUp(() {
    checkAuthStatus = _MockCheckAuthStatus();
    getCurrentUser = _MockGetCurrentUser();
    sendOtp = _MockSendOtp();
    verifyOtp = _MockVerifyOtp();
    updateProfile = _MockUpdateProfile();
    authRepository = _MockAuthRepository();
  });

  AuthBloc buildBloc() {
    return AuthBloc(
      checkAuthStatus: checkAuthStatus,
      getCurrentUser: getCurrentUser,
      sendOtp: sendOtp,
      verifyOtp: verifyOtp,
      updateProfile: updateProfile,
      authRepository: authRepository,
    );
  }

  blocTest<AuthBloc, AuthState>(
    'emits otpSent after mobile submit',
    build: () {
      when(() => sendOtp(any())).thenAnswer((_) async {});
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AuthMobileSubmitted('9876543210')),
    expect: () => [
      isA<AuthState>()
          .having((s) => s.isLoading, 'loading', true)
          .having((s) => s.mobileNumber, 'mobile', '9876543210'),
      isA<AuthState>()
          .having((s) => s.status, 'status', AuthStatus.otpSent)
          .having((s) => s.isLoading, 'loading', false)
          .having(
            (s) => s.resendSeconds,
            'resend',
            AppConstants.otpResendSeconds,
          ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emits profileIncomplete after demo OTP verify',
    build: () {
      when(() => verifyOtp(any())).thenAnswer((_) async => user);
      return buildBloc();
    },
    seed: () => const AuthState(
      status: AuthStatus.otpSent,
      mobileNumber: '9876543210',
    ),
    act: (bloc) => bloc.add(const AuthOtpSubmitted(AppConstants.demoOtp)),
    expect: () => [
      isA<AuthState>().having((s) => s.isLoading, 'loading', true),
      isA<AuthState>()
          .having((s) => s.status, 'status', AuthStatus.profileIncomplete)
          .having((s) => s.user?.mobileNumber, 'mobile', '9876543210'),
    ],
  );
}
