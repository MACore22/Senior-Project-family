/// Local accounts are independent; this model does not imply family pairing.
enum AccountRole { parent, child }

class LocalAccount {
  const LocalAccount({
    required this.id,
    required this.displayName,
    required this.identifier,
    required this.role,
    this.age,
  });
  final String id;
  final String displayName;
  final String identifier;
  final AccountRole role;
  final int? age;
}

/// Implementations must persist password verifiers, never plaintext passwords.
/// Each app owns its own local store; no implicit cross-account sharing occurs.
abstract interface class AccountRepository {
  Future<LocalAccount?> restoreSession();
  Future<LocalAccount> register({
    required String displayName,
    required String identifier,
    required String password,
    required AccountRole role,
    int? age,
  });
  Future<LocalAccount?> signIn({
    required String identifier,
    required String password,
  });
  Future<void> signOut();
  Future<void> deleteAccount(String accountId);
}
