// Unit test cho AuthRepositoryImpl và AuthController (100% offline SharedPreferences).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhac_nho/application/providers.dart';
import 'package:nhac_nho/data/auth_repository_impl.dart';
import 'package:nhac_nho/domain/entities/user_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late AuthRepositoryImpl repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    var tick = 0;
    repo = AuthRepositoryImpl(
      prefs,
      clock: () => DateTime.utc(2026, 12, 5, 8, 0, tick++),
    );
  });

  group('AuthRepositoryImpl', () {
    test('đăng ký thành công, băm mật khẩu và tự động đăng nhập phiên hiện tại', () async {
      final result = await repo.register(
        displayName: 'Lan Anh',
        identifier: 'LanAnh@Local.vn',
        password: 'secret123',
        personaMode: ExperiencePersona.standard,
      );

      expect(result.success, isTrue);
      expect(result.account, isNotNull);
      expect(result.account!.displayName, 'Lan Anh');
      expect(result.account!.passwordHash, isNot('secret123'));
      expect(result.account!.passwordHash.length, 64);
      expect(result.account!.hasCompletedProfileSetup, isFalse);

      final current = await repo.getCurrentAccount();
      expect(current, result.account);
    });

    test('từ chối đầu vào không hợp lệ với thông báo tiếng Việt rõ ràng', () async {
      final emptyName = await repo.register(
        displayName: '   ',
        identifier: 'user1',
        password: '1234',
        personaMode: ExperiencePersona.standard,
      );
      expect(emptyName.success, isFalse);
      expect(emptyName.errorMessage, isNotEmpty);

      final shortId = await repo.register(
        displayName: 'An',
        identifier: 'ab',
        password: '1234',
        personaMode: ExperiencePersona.standard,
      );
      expect(shortId.success, isFalse);
      expect(shortId.errorMessage, contains('3'));

      final shortPass = await repo.register(
        displayName: 'An',
        identifier: 'an_user',
        password: '123',
        personaMode: ExperiencePersona.standard,
      );
      expect(shortPass.success, isFalse);
      expect(shortPass.errorMessage, contains('4'));
    });

    test('từ chối trùng identifier không phân biệt chữ hoa/thường', () async {
      final first = await repo.register(
        displayName: 'Minh',
        identifier: 'MinhDev',
        password: 'pass1234',
        personaMode: ExperiencePersona.standard,
      );
      expect(first.success, isTrue);

      final duplicate = await repo.register(
        displayName: 'Minh Khác',
        identifier: '  minhdev ',
        password: 'pass5678',
        personaMode: ExperiencePersona.standard,
      );
      expect(duplicate.success, isFalse);
      expect(duplicate.errorMessage, contains('tồn tại'));
    });

    test('đăng nhập đúng/sai mật khẩu và sai tài khoản', () async {
      await repo.register(
        displayName: 'Hùng',
        identifier: 'hung.tran',
        password: 'myPassword',
        personaMode: ExperiencePersona.standard,
      );
      await repo.logout();
      expect(await repo.getCurrentAccount(), isNull);

      final wrongPass = await repo.login(
        identifier: 'HUNG.TRAN',
        password: 'wrongPassword',
      );
      expect(wrongPass.success, isFalse);
      expect(wrongPass.errorMessage, contains('Mật khẩu'));

      final missingUser = await repo.login(
        identifier: 'khong_ton_tai',
        password: 'myPassword',
      );
      expect(missingUser.success, isFalse);
      expect(missingUser.errorMessage, contains('Không tìm thấy'));

      final ok = await repo.login(
        identifier: 'HUNG.TRAN',
        password: 'myPassword',
      );
      expect(ok.success, isTrue);
      expect(ok.account?.displayName, 'Hùng');
      expect((await repo.getCurrentAccount())?.id, ok.account?.id);
    });

    test('markProfileSetupCompleted cập nhật trạng thái thiết lập, jobTitle và personaMode', () async {
      final reg = await repo.register(
        displayName: 'Bác Bình',
        identifier: 'bacbinh',
        password: '1234',
        personaMode: ExperiencePersona.standard,
      );
      final id = reg.account!.id;

      await repo.markProfileSetupCompleted(
        id,
        jobTitle: 'Người lớn tuổi / Dưỡng sinh',
        personaMode: ExperiencePersona.seniorEasy,
      );

      final updated = await repo.getCurrentAccount();
      expect(updated, isNotNull);
      expect(updated!.hasCompletedProfileSetup, isTrue);
      expect(updated.jobTitle, 'Người lớn tuổi / Dưỡng sinh');
      expect(updated.personaMode, ExperiencePersona.seniorEasy);
    });

    test('logout giữ lại danh sách tài khoản, deleteAccount xóa vĩnh viễn và đăng xuất', () async {
      final reg = await repo.register(
        displayName: 'Bé Na',
        identifier: 'bena2018',
        password: '1234',
        personaMode: ExperiencePersona.kidsFun,
      );
      final id = reg.account!.id;

      await repo.logout();
      expect(await repo.getCurrentAccount(), isNull);
      expect((await repo.getAllAccounts()).length, 1);

      await repo.login(identifier: 'bena2018', password: '1234');
      expect(await repo.getCurrentAccount(), isNotNull);

      await repo.deleteAccount(id);
      expect(await repo.getCurrentAccount(), isNull);
      expect(await repo.getAllAccounts(), isEmpty);
    });
  });

  group('AuthController provider', () {
    test('luồng register -> completeProfileSetup -> logout -> login -> deleteCurrentAccount', () async {
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(authControllerProvider.future), isNull);

      final controller = container.read(authControllerProvider.notifier);
      final reg = await controller.register(
        displayName: 'Thảo',
        identifier: 'thao.le',
        password: 'abcd',
        personaMode: ExperiencePersona.standard,
      );
      expect(reg.success, isTrue);
      expect(container.read(authControllerProvider).value?.displayName, 'Thảo');

      await controller.completeProfileSetup(
        jobTitle: 'Tự do / Sáng tạo',
        personaMode: ExperiencePersona.standard,
      );
      expect(
        container.read(authControllerProvider).value?.hasCompletedProfileSetup,
        isTrue,
      );

      await controller.logout();
      expect(container.read(authControllerProvider).value, isNull);

      final login = await controller.login(
        identifier: 'thao.le',
        password: 'abcd',
      );
      expect(login.success, isTrue);
      expect(container.read(authControllerProvider).value?.displayName, 'Thảo');

      await controller.deleteCurrentAccount();
      expect(container.read(authControllerProvider).value, isNull);
      expect(await container.read(authRepositoryProvider).getAllAccounts(), isEmpty);
    });
  });
}
