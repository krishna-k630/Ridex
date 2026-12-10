import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required AuthLocalDataSource localDataSource,
  })  : _remote = remoteDataSource,
        _local = localDataSource;

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  Future<bool> isLoggedIn() => _local.isLoggedIn();

  @override
  Future<UserEntity?> getCurrentUser() async {
    try {
      return await _local.getCachedUser();
    } on CacheException {
      throw const CacheFailure();
    }
  }

  @override
  Future<void> sendOtp({required String mobileNumber}) async {
    try {
      await _remote.sendOtp(mobileNumber: mobileNumber);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    }
  }

  @override
  Future<UserEntity> verifyOtp({
    required String mobileNumber,
    required String otp,
  }) async {
    try {
      final result = await _remote.verifyOtp(
        mobileNumber: mobileNumber,
        otp: otp,
      );
      await _local.cacheSession(token: result.token, user: result.user);
      return result.user;
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } on CacheException {
      throw const CacheFailure();
    }
  }

  @override
  Future<UserEntity> updateProfile({
    required String fullName,
    String? email,
  }) async {
    try {
      final UserModel? cached = await _local.getCachedUser();
      if (cached == null) {
        throw const AuthFailure('Please sign in again.');
      }

      final UserModel updated = await _remote.updateProfile(
        userId: cached.id,
        fullName: fullName,
        email: email,
      );
      await _local.cacheUser(updated);
      return updated;
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } on CacheException {
      throw const CacheFailure();
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _local.clearSession();
    } on CacheException {
      throw const CacheFailure();
    }
  }
}
