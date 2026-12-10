part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthStarted extends AuthEvent {
  const AuthStarted();
}

class AuthMobileSubmitted extends AuthEvent {
  const AuthMobileSubmitted(this.mobileNumber);

  final String mobileNumber;

  @override
  List<Object?> get props => [mobileNumber];
}

class AuthOtpSubmitted extends AuthEvent {
  const AuthOtpSubmitted(this.otp);

  final String otp;

  @override
  List<Object?> get props => [otp];
}

class AuthOtpResendRequested extends AuthEvent {
  const AuthOtpResendRequested();
}

class AuthResendTick extends AuthEvent {
  const AuthResendTick();
}

class AuthProfileSubmitted extends AuthEvent {
  const AuthProfileSubmitted({
    required this.fullName,
    this.email,
  });

  final String fullName;
  final String? email;

  @override
  List<Object?> get props => [fullName, email];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}
