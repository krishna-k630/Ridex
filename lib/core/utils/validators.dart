import '../constants/app_constants.dart';

abstract final class Validators {
  static String? mobileNumber(String? value) {
    final String input = (value ?? '').trim();
    if (input.isEmpty) {
      return 'Please enter your mobile number';
    }
    if (input.length != AppConstants.mobileNumberLength) {
      return 'Enter a valid 10-digit mobile number';
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(input)) {
      return 'Enter a valid Indian mobile number';
    }
    return null;
  }

  static String? otp(String? value) {
    final String input = (value ?? '').trim();
    if (input.isEmpty) {
      return 'Please enter the OTP';
    }
    if (input.length != AppConstants.otpLength) {
      return 'OTP must be ${AppConstants.otpLength} digits';
    }
    if (!RegExp(r'^\d+$').hasMatch(input)) {
      return 'OTP must contain only digits';
    }
    return null;
  }

  static String? name(String? value) {
    final String input = (value ?? '').trim();
    if (input.isEmpty) {
      return 'Please enter your name';
    }
    if (input.length < 2) {
      return 'Name looks too short';
    }
    return null;
  }

  static String? email(String? value) {
    final String input = (value ?? '').trim();
    if (input.isEmpty) {
      return null; // optional
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(input)) {
      return 'Enter a valid email address';
    }
    return null;
  }
}
