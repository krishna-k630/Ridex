import '../../../../core/usecases/usecase.dart';
import '../repositories/auth_repository.dart';

class SendOtpParams {
  const SendOtpParams({required this.mobileNumber});

  final String mobileNumber;
}

class SendOtpUseCase implements UseCase<void, SendOtpParams> {
  SendOtpUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<void> call(SendOtpParams params) {
    return _repository.sendOtp(mobileNumber: params.mobileNumber);
  }
}
