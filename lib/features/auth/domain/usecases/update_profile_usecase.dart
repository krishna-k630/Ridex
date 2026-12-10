import '../../../../core/usecases/usecase.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class UpdateProfileParams {
  const UpdateProfileParams({
    required this.fullName,
    this.email,
  });

  final String fullName;
  final String? email;
}

class UpdateProfileUseCase implements UseCase<UserEntity, UpdateProfileParams> {
  UpdateProfileUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<UserEntity> call(UpdateProfileParams params) {
    return _repository.updateProfile(
      fullName: params.fullName,
      email: params.email,
    );
  }
}
