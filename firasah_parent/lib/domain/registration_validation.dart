import 'account_repository.dart';

enum RegistrationError {
  nameRequired,
  identifierRequired,
  passwordTooShort,
  passwordMismatch,
  invalidAge,
}

/// Validation only. Password hashing and persistence belong in the repository.
Set<RegistrationError> validateRegistration({
  required String displayName,
  required String identifier,
  required String password,
  required String confirmation,
  required AccountRole role,
  int? age,
}) {
  return {
    if (displayName.trim().isEmpty) RegistrationError.nameRequired,
    if (identifier.trim().isEmpty) RegistrationError.identifierRequired,
    if (password.length < 8) RegistrationError.passwordTooShort,
    if (password != confirmation) RegistrationError.passwordMismatch,
    if (role == AccountRole.child && (age == null || age < 1 || age > 17))
      RegistrationError.invalidAge,
  };
}
