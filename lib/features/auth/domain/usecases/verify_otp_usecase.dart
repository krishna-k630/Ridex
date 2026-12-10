import '../../../../core/usecases/usecase.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class VerifyOtpParams {
  const VerifyOtpParams({
    required this.mobileNumber,
    required this.otp,
  });

  final String mobileNumber;
  final String otp;
}

class VerifyOtpUseCase implements UseCase<UserEntity, VerifyOtpParams> {
  VerifyOtpUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<UserEntity> call(VerifyOtpParams params) {
    return _repository.verifyOtp(
      mobileNumber: params.mobileNumber,
      otp: params.otp,
    );
  }
}
