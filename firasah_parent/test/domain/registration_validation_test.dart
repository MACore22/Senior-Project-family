import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/domain/account_repository.dart';
import 'package:firasah_parent/domain/registration_validation.dart';

void main() {
  test('requires a child age in the supported range', () {
    expect(
      validateRegistration(
        displayName: 'Child',
        identifier: 'child',
        password: 'password123',
        confirmation: 'password123',
        role: AccountRole.child,
      ),
      contains(RegistrationError.invalidAge),
    );
    expect(
      validateRegistration(
        displayName: 'Child',
        identifier: 'child',
        password: 'password123',
        confirmation: 'password123',
        role: AccountRole.child,
        age: 12,
      ),
      isEmpty,
    );
  });
  test('rejects mismatched or short passwords and blank names', () {
    expect(
      validateRegistration(
        displayName: ' ',
        identifier: '',
        password: 'short',
        confirmation: 'other',
        role: AccountRole.parent,
      ),
      containsAll([
        RegistrationError.nameRequired,
        RegistrationError.identifierRequired,
        RegistrationError.passwordTooShort,
        RegistrationError.passwordMismatch,
      ]),
    );
  });
}
