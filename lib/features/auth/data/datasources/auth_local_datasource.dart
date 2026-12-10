import 'dart:convert';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../services/storage/local_storage_service.dart';
import '../../../../services/storage/secure_storage_service.dart';
import '../models/user_model.dart';

abstract class AuthLocalDataSource {
  Future<bool> isLoggedIn();
  Future<UserModel?> getCachedUser();
  Future<void> cacheSession({
    required String token,
    required UserModel user,
  });
  Future<void> cacheUser(UserModel user);
  Future<void> clearSession();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  AuthLocalDataSourceImpl({
    required LocalStorageService localStorage,
    required SecureStorageService secureStorage,
  })  : _localStorage = localStorage,
        _secureStorage = secureStorage;

  final LocalStorageService _localStorage;
  final SecureStorageService _secureStorage;

  @override
  Future<bool> isLoggedIn() async {
    return _localStorage.getBool(StorageKeys.isLoggedIn) ?? false;
  }

  @override
  Future<UserModel?> getCachedUser() async {
    final String? raw = _localStorage.getString(StorageKeys.userProfile);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Map<String, dynamic> json =
          jsonDecode(raw) as Map<String, dynamic>;
      return UserModel.fromJson(json);
    } catch (_) {
      throw const CacheException('Corrupt user profile cache');
    }
  }

  @override
  Future<void> cacheSession({
    required String token,
    required UserModel user,
  }) async {
    await _secureStorage.write(StorageKeys.authToken, token);
    await _localStorage.setBool(StorageKeys.isLoggedIn, true);
    await cacheUser(user);
  }

  @override
  Future<void> cacheUser(UserModel user) async {
    await _localStorage.setString(
      StorageKeys.userProfile,
      jsonEncode(user.toJson()),
    );
  }

  @override
  Future<void> clearSession() async {
    await _secureStorage.delete(StorageKeys.authToken);
    await _secureStorage.delete(StorageKeys.refreshToken);
    await _localStorage.remove(StorageKeys.userProfile);
    await _localStorage.setBool(StorageKeys.isLoggedIn, false);
  }
}
