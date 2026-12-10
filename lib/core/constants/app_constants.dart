/// App-wide constants for RideX customer app.
abstract final class AppConstants {
  static const String appName = 'RideX';
  static const String appTagline = 'Premium rides, every day';
  static const String countryCode = '+91';
  static const String countryName = 'India';
  static const String currencyCode = 'INR';
  static const String currencySymbol = '₹';
  static const String defaultCity = 'Hyderabad';

  /// Demo-only OTP used by mock authentication. Not for production.
  static const String demoOtp = '123456';
  static const int otpLength = 6;
  static const int otpResendSeconds = 30;
  static const int mobileNumberLength = 10;

  static const Duration splashDuration = Duration(milliseconds: 2200);
  static const Duration pageTransition = Duration(milliseconds: 320);
  static const Duration mockNetworkDelay = Duration(milliseconds: 900);
}
