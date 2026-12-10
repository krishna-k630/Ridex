import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<bool> isLoggedIn();

  Future<UserEntity?> getCurrentUser();

  /// Sends OTP to [mobileNumber]. Demo implementation always succeeds.
  Future<void> sendOtp({required String mobileNumber});

  /// Verifies OTP. Demo OTP is documented in AppConstants.
  Future<UserEntity> verifyOtp({
    required String mobileNumber,
    required String otp,
  });

  Future<UserEntity> updateProfile({
    required String fullName,
    String? email,
  });

  Future<void> logout();
}
