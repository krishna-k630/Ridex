import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/user_model.dart';

/// Contract for remote auth APIs. Mock implementation is used in Phase 1.
abstract class AuthRemoteDataSource {
  Future<void> sendOtp({required String mobileNumber});

  Future<({String token, UserModel user})> verifyOtp({
    required String mobileNumber,
    required String otp,
  });

  Future<UserModel> updateProfile({
    required String userId,
    required String fullName,
    String? email,
  });
}

/// Demo-only remote auth. Accepts OTP [AppConstants.demoOtp] only.
class MockAuthRemoteDataSource implements AuthRemoteDataSource {
  UserModel? _sessionUser;

  @override
  Future<void> sendOtp({required String mobileNumber}) async {
    await Future<void>.delayed(AppConstants.mockNetworkDelay);
    // Always succeeds in demo mode.
  }

  @override
  Future<({String token, UserModel user})> verifyOtp({
    required String mobileNumber,
    required String otp,
  }) async {
    await Future<void>.delayed(AppConstants.mockNetworkDelay);

    if (otp != AppConstants.demoOtp) {
      throw const AuthException(
        'Invalid OTP. Demo OTP is ${AppConstants.demoOtp}.',
      );
    }

    final UserModel? existing = _sessionUser;
    final UserModel user = existing != null &&
            existing.mobileNumber == mobileNumber
        ? existing
        : UserModel(
            id: 'usr_${mobileNumber.substring(mobileNumber.length - 4)}',
            mobileNumber: mobileNumber,
            fullName: '',
            isProfileComplete: false,
          );

    _sessionUser = user;
    return (token: 'demo_token_$mobileNumber', user: user);
  }

  @override
  Future<UserModel> updateProfile({
    required String userId,
    required String fullName,
    String? email,
  }) async {
    await Future<void>.delayed(AppConstants.mockNetworkDelay);

    final UserModel? current = _sessionUser;
    if (current == null || current.id != userId) {
      throw const AuthException('No authenticated user found.');
    }

    final UserModel updated = UserModel(
      id: current.id,
      mobileNumber: current.mobileNumber,
      fullName: fullName.trim(),
      email: email?.trim().isEmpty == true ? null : email?.trim(),
      profileImageUrl: current.profileImageUrl,
      isProfileComplete: true,
    );
    _sessionUser = updated;
    return updated;
  }
}
