// Triển khai AuthRepository lưu tài khoản cục bộ bằng SharedPreferences (100% offline).

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../domain/entities/user_account.dart';
import '../domain/entities/user_settings.dart';
import '../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._prefs, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  @override
  Future<List<UserAccount>> getAllAccounts() async {
    final raw = _prefs.getString(StorageKeys.localAccounts);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (item) => UserAccount.fromMap(Map<String, Object?>.from(item)),
            )
            .toList();
      }
    } catch (_) {
      // Nếu dữ liệu bị hỏng, trả về danh sách rỗng an toàn.
    }
    return const [];
  }

  @override
  Future<UserAccount?> getCurrentAccount() async {
    final currentId = _prefs.getString(StorageKeys.currentAccountId);
    if (currentId == null || currentId.isEmpty) {
      return null;
    }
    final accounts = await getAllAccounts();
    for (final account in accounts) {
      if (account.id == currentId) {
        return account;
      }
    }
    return null;
  }

  @override
  Future<AuthResult> register({
    required String displayName,
    required String identifier,
    required String password,
    required ExperiencePersona personaMode,
  }) async {
    final cleanName = displayName.trim();
    final cleanIdentifier = identifier.trim();

    if (cleanName.isEmpty) {
      return const AuthResult.failure('Vui lòng nhập tên hiển thị.');
    }
    if (cleanIdentifier.length < 3) {
      return const AuthResult.failure(
        'Tên đăng nhập hoặc email phải có ít nhất 3 ký tự.',
      );
    }
    if (password.length < 4) {
      return const AuthResult.failure(
        'Mật khẩu phải có ít nhất 4 ký tự.',
      );
    }

    final accounts = await getAllAccounts();
    final normalizedId = cleanIdentifier.toLowerCase();
    final exists = accounts.any(
      (a) => a.identifier.trim().toLowerCase() == normalizedId,
    );
    if (exists) {
      return const AuthResult.failure(
        'Tài khoản này đã tồn tại trên thiết bị. Vui lòng đăng nhập hoặc chọn tên khác.',
      );
    }

    final now = _clock();
    final createdAt = now.toIso8601String();
    final accountId = 'acc_${now.microsecondsSinceEpoch}_${accounts.length}';
    final salt = LocalPasswordHasher.generateSalt(
      '$normalizedId|$createdAt|${accounts.length}',
    );
    final passwordHash = LocalPasswordHasher.hash(password, salt);

    final newAccount = UserAccount(
      id: accountId,
      displayName: cleanName,
      identifier: cleanIdentifier,
      passwordHash: passwordHash,
      salt: salt,
      personaMode: personaMode,
      hasCompletedProfileSetup: false,
      createdAt: createdAt,
    );

    final updated = [...accounts, newAccount];
    await _saveAccounts(updated);
    await _prefs.setString(StorageKeys.currentAccountId, newAccount.id);

    return AuthResult.ok(newAccount);
  }

  @override
  Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    final cleanIdentifier = identifier.trim();
    if (cleanIdentifier.isEmpty) {
      return const AuthResult.failure('Vui lòng nhập tên đăng nhập hoặc email.');
    }
    if (password.isEmpty) {
      return const AuthResult.failure('Vui lòng nhập mật khẩu.');
    }

    final accounts = await getAllAccounts();
    final normalizedId = cleanIdentifier.toLowerCase();

    UserAccount? found;
    for (final account in accounts) {
      if (account.identifier.trim().toLowerCase() == normalizedId) {
        found = account;
        break;
      }
    }

    if (found == null) {
      return const AuthResult.failure(
        'Không tìm thấy tài khoản trên thiết bị. Vui lòng kiểm tra lại hoặc tạo tài khoản mới.',
      );
    }

    final valid = LocalPasswordHasher.verify(
      password,
      found.salt,
      found.passwordHash,
    );
    if (!valid) {
      return const AuthResult.failure('Mật khẩu không đúng. Vui lòng thử lại.');
    }

    await _prefs.setString(StorageKeys.currentAccountId, found.id);
    return AuthResult.ok(found);
  }

  @override
  Future<void> markProfileSetupCompleted(
    String accountId, {
    String? jobTitle,
    ExperiencePersona? personaMode,
  }) async {
    final accounts = await getAllAccounts();
    var changed = false;
    final updated = <UserAccount>[];

    for (final account in accounts) {
      if (account.id == accountId) {
        changed = true;
        updated.add(
          account.copyWith(
            hasCompletedProfileSetup: true,
            jobTitle: jobTitle ?? account.jobTitle,
            personaMode: personaMode ?? account.personaMode,
          ),
        );
      } else {
        updated.add(account);
      }
    }

    if (changed) {
      await _saveAccounts(updated);
    }
  }

  @override
  Future<void> logout() async {
    await _prefs.remove(StorageKeys.currentAccountId);
  }

  @override
  Future<void> deleteAccount(String accountId) async {
    final accounts = await getAllAccounts();
    final remaining = accounts.where((a) => a.id != accountId).toList();
    await _saveAccounts(remaining);

    final currentId = _prefs.getString(StorageKeys.currentAccountId);
    if (currentId == accountId) {
      await _prefs.remove(StorageKeys.currentAccountId);
    }
  }

  Future<void> _saveAccounts(List<UserAccount> accounts) async {
    await _prefs.setString(
      StorageKeys.localAccounts,
      jsonEncode(accounts.map((a) => a.toMap()).toList()),
    );
  }
}
