import 'package:expense_tracker/services/auth_identifier_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthIdentifierHelper', () {
    test('recognizes valid emails and lowercases them', () {
      expect(AuthIdentifierHelper.isEmail('User@Example.COM'), isTrue);
      expect(
        AuthIdentifierHelper.toAuthEmail('  User@Example.COM '),
        'user@example.com',
      );
      expect(AuthIdentifierHelper.validateIdentifier('user@example.com'), isNull);
    });

    test('normalizes BD local and E.164 phone numbers identically', () {
      expect(AuthIdentifierHelper.isPhone('01712345678'), isTrue);
      expect(AuthIdentifierHelper.isPhone('+8801712345678'), isTrue);

      final localEmail = AuthIdentifierHelper.toAuthEmail('01712345678');
      final e164Email = AuthIdentifierHelper.toAuthEmail('+880 1712-345678');

      expect(localEmail, e164Email);
      expect(AuthIdentifierHelper.isSyntheticPhoneEmail(localEmail), isTrue);
      expect(
        AuthIdentifierHelper.extractPhoneFromSyntheticEmail(localEmail),
        '+8801712345678',
      );
    });

    test('rejects invalid identifiers and weak passwords', () {
      expect(AuthIdentifierHelper.validateIdentifier(''), isNotNull);
      expect(AuthIdentifierHelper.validateIdentifier('abc'), isNotNull);
      expect(AuthIdentifierHelper.validatePassword('12345'), isNotNull);
      expect(AuthIdentifierHelper.validatePassword('123456'), isNull);
    });
  });
}
