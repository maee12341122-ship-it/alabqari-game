import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/core/auth_validation.dart';

void main() {
  group('AuthValidation', () {
    test('accepts a normalized valid email and rejects malformed values', () {
      expect(AuthValidation.email('  parent@example.com  '), isNull);
      expect(AuthValidation.email('not-an-email'), isNotNull);
      expect(AuthValidation.email(''), isNotNull);
      expect(AuthValidation.email('a b@example.com'), isNotNull);
    });

    test('enforces password length and maximum size', () {
      expect(AuthValidation.password('12345678'), isNull);
      expect(AuthValidation.password('short'), isNotNull);
      expect(AuthValidation.password(List<String>.filled(129, 'x').join()), isNotNull);
    });

    test('accepts six- and eight-digit email OTPs only', () {
      expect(AuthValidation.otp('123456'), isNull);
      expect(AuthValidation.otp('12345678'), isNull);
      expect(AuthValidation.otp('12345'), isNotNull);
      expect(AuthValidation.otp('1234567'), isNotNull);
      expect(AuthValidation.otp('12a456'), isNotNull);
      expect(AuthValidation.otp('123456789'), isNotNull);
    });

    test('validates parent display names', () {
      expect(AuthValidation.displayName('أحمد'), isNull);
      expect(AuthValidation.displayName(' '), isNotNull);
      expect(AuthValidation.displayName(List<String>.filled(61, 'x').join()), isNotNull);
    });

    test('requires matching confirmation passwords', () {
      expect(AuthValidation.confirmPassword('Password123', 'Password123'), isNull);
      expect(AuthValidation.confirmPassword('Password123', 'Password124'), isNotNull);
    });
  });
}
