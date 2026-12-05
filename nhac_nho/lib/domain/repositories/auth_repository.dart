// Giao diện AuthRepository thuần Dart cho quản lý tài khoản ngoại tuyến trên thiết bị.

import '../entities/user_account.dart';
import '../entities/user_settings.dart';

class AuthResult {
  const AuthResult({
    required this.success,
    this.account,
    this.errorMessage,
  });

  const AuthResult.ok(UserAccount this.account)
      : success = true,
        errorMessage = null;

  const AuthResult.failure(String this.errorMessage)
      : success = false,
        account = null;

  final bool success;
  final UserAccount? account;
  final String? errorMessage;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuthResult &&
        other.success == success &&
        other.account == account &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(success, account, errorMessage);
}

abstract class AuthRepository {
  Future<UserAccount?> getCurrentAccount();

  Future<List<UserAccount>> getAllAccounts();

  Future<AuthResult> register({
    required String displayName,
    required String identifier,
    required String password,
    required ExperiencePersona personaMode,
  });

  Future<AuthResult> login({
    required String identifier,
    required String password,
  });

  Future<void> markProfileSetupCompleted(
    String accountId, {
    String? jobTitle,
    ExperiencePersona? personaMode,
  });

  Future<void> logout();

  Future<void> deleteAccount(String accountId);
}
