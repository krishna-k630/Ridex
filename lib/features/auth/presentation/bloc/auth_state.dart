part of 'auth_bloc.dart';

enum AuthStatus {
  unknown,
  unauthenticated,
  otpSent,
  authenticated,
  profileIncomplete,
  failure,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.mobileNumber = '',
    this.user,
    this.message,
    this.isLoading = false,
    this.resendSeconds = 0,
  });

  final AuthStatus status;
  final String mobileNumber;
  final UserEntity? user;
  final String? message;
  final bool isLoading;
  final int resendSeconds;

  AuthState copyWith({
    AuthStatus? status,
    String? mobileNumber,
    UserEntity? user,
    String? message,
    bool? isLoading,
    int? resendSeconds,
    bool clearMessage = false,
    bool clearUser = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      user: clearUser ? null : (user ?? this.user),
      message: clearMessage ? null : (message ?? this.message),
      isLoading: isLoading ?? this.isLoading,
      resendSeconds: resendSeconds ?? this.resendSeconds,
    );
  }

  @override
  List<Object?> get props => [
        status,
        mobileNumber,
        user,
        message,
        isLoading,
        resendSeconds,
      ];
}
