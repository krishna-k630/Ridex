import '../../../../core/usecases/usecase.dart';
import '../repositories/auth_repository.dart';

class CheckAuthStatusUseCase implements UseCase<bool, NoParams> {
  CheckAuthStatusUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<bool> call(NoParams params) {
    return _repository.isLoggedIn();
  }
}
