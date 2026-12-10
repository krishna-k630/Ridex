import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/core/constants/app_constants.dart';
import 'package:ridex_customer/core/utils/validators.dart';

void main() {
  group('Validators', () {
    test('accepts valid Indian mobile numbers', () {
      expect(Validators.mobileNumber('9876543210'), isNull);
      expect(Validators.mobileNumber('6123456789'), isNull);
    });

    test('rejects invalid mobile numbers', () {
      expect(Validators.mobileNumber('12345'), isNotNull);
      expect(Validators.mobileNumber('5123456789'), isNotNull);
      expect(Validators.mobileNumber(''), isNotNull);
    });

    test('validates demo OTP length', () {
      expect(Validators.otp(AppConstants.demoOtp), isNull);
      expect(Validators.otp('12'), isNotNull);
    });
  });
}
