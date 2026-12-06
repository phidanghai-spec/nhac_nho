// Widget tests kiểm tra luồng Đăng ký -> Thiết lập hồ sơ 3 bước -> Gợi ý Preset -> Home và kiểm thử accessibility textScaler = 2.0.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nhac_nho/application/providers.dart';
import 'package:nhac_nho/data/web_preview_repositories.dart';
import 'package:nhac_nho/main.dart';
import 'package:nhac_nho/presentation/screens/auth_screen.dart';
import 'package:nhac_nho/presentation/screens/onboarding_wizard_screen.dart';
import 'package:nhac_nho/presentation/theme/app_theme.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi');
  });

  testWidgets(
    'Luồng đầy đủ: /auth (Đăng ký) -> /onboarding (3 bước) -> /onboarding/presets -> /home',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final reminderRepo = InMemoryReminderRepository();
      final medRepo = InMemoryMedicationRepository();
      final scheduler = NoopWebNotificationScheduler();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            reminderRepositoryProvider.overrideWithValue(reminderRepo),
            medicationRepositoryProvider.overrideWithValue(medRepo),
            notificationSchedulerProvider.overrideWithValue(scheduler),
          ],
          child: const NhacNhoApp(initialLocation: '/auth'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();

      // Đang ở /auth chế độ Đăng ký
      expect(find.text('Tạo tài khoản & Thiết lập hồ sơ'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('auth_display_name')),
        'Minh Anh',
      );
      await tester.enterText(
        find.byKey(const Key('auth_identifier')),
        'minhanh@local.vn',
      );
      await tester.enterText(
        find.byKey(const Key('auth_password')),
        '123456',
      );

      final submitBtn = find.byKey(const Key('auth_submit_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Đã chuyển sang /onboarding Bước 1
      expect(find.textContaining('BƯỚC 1 / 3'), findsOneWidget);
      final studentChip = find.byKey(const Key('job_chip_student'));
      await tester.ensureVisible(studentChip);
      await tester.tap(studentChip);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();

      // Bước 2: Giờ ăn & Dinh dưỡng
      expect(find.textContaining('BƯỚC 2 / 3'), findsOneWidget);
      expect(find.text('Bữa sáng'), findsOneWidget);
      expect(find.text('Bữa trưa'), findsOneWidget);
      expect(find.text('Bữa phụ chiều'), findsOneWidget);
      expect(find.text('Bữa tối'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();

      // Bước 3: Thể trạng & Live Bento Preview
      expect(find.textContaining('BƯỚC 3 / 3'), findsOneWidget);
      expect(find.byKey(const Key('onboarding_live_preview')), findsOneWidget);
      expect(find.text('Xem bộ lịch gợi ý cho bạn'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();

      // Màn hình /onboarding/presets hiển thị lịch cá nhân & gợi ý tùy chọn
      expect(find.byKey(const Key('custom_schedule_hero')), findsOneWidget);
      final applyBtn = find.byKey(const Key('apply_recommended_preset_button'));
      await tester.scrollUntilVisible(
        applyBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recommended_preset_hero')), findsOneWidget);
      expect(find.text('ĐỀ XUẤT DÀNH RIÊNG CHO BẠN'), findsOneWidget);
      expect(find.text('Học sinh / Sinh viên'), findsWidgets);

      await tester.tap(applyBtn);
      await tester.pumpAndSettle();

      // Đã vào /home với lời chào cá nhân hóa và lịch đã được tạo
      expect(find.text('Chào Minh Anh'), findsOneWidget);
      expect(find.text('Tủ thuốc'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Luồng cá nhân không ép preset: chọn "Bắt đầu theo đúng lịch tôi vừa nhập" -> /home',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final reminderRepo = InMemoryReminderRepository();
      final medRepo = InMemoryMedicationRepository();
      final scheduler = NoopWebNotificationScheduler();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            reminderRepositoryProvider.overrideWithValue(reminderRepo),
            medicationRepositoryProvider.overrideWithValue(medRepo),
            notificationSchedulerProvider.overrideWithValue(scheduler),
          ],
          child: const NhacNhoApp(initialLocation: '/auth'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('auth_display_name')),
        'Hoàng Nam',
      );
      await tester.enterText(
        find.byKey(const Key('auth_identifier')),
        'nam@local.vn',
      );
      await tester.enterText(
        find.byKey(const Key('auth_password')),
        '123456',
      );

      final submitBtn = find.byKey(const Key('auth_submit_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Bước 1 -> Bước 2 -> Bước 3 -> Xác nhận lịch cá nhân
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('Lịch cá nhân của riêng bạn'), findsOneWidget);

      final customBtn = find.byKey(const Key('apply_custom_schedule_button'));
      await tester.ensureVisible(customBtn);

      // Kiểm tra mục gợi ý mẫu tùy chọn và ExpansionTile 8 bộ lịch mẫu
      final otherPresetsFinder = find.text('Xem thêm 8 bộ lịch mẫu khác');
      await tester.scrollUntilVisible(
        otherPresetsFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Hoặc tham khảo gợi ý mẫu (Tùy chọn)'),
        findsOneWidget,
      );
      expect(otherPresetsFinder, findsOneWidget);

      // Cuộn lên lại để bấm nút lịch cá nhân
      await tester.scrollUntilVisible(
        customBtn,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(customBtn);
      await tester.pumpAndSettle();

      expect(find.text('Chào Hoàng Nam'), findsOneWidget);
      final savedReminders = await reminderRepo.getAllReminders();
      expect(savedReminders, isNotEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Accessibility: /auth và /onboarding không overflow tại 390x844 với textScaler = 2.0',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final reminderRepo = InMemoryReminderRepository();
      final medRepo = InMemoryMedicationRepository();
      final scheduler = NoopWebNotificationScheduler();

      // 1. Kiểm tra AuthScreen ở 390x844, textScaler = 2.0
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            reminderRepositoryProvider.overrideWithValue(reminderRepo),
            medicationRepositoryProvider.overrideWithValue(medRepo),
            notificationSchedulerProvider.overrideWithValue(scheduler),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 2. Kiểm tra OnboardingWizardScreen cả 3 bước ở 390x844, textScaler = 2.0
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            reminderRepositoryProvider.overrideWithValue(reminderRepo),
            medicationRepositoryProvider.overrideWithValue(medRepo),
            notificationSchedulerProvider.overrideWithValue(scheduler),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const OnboardingWizardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Sang bước 2
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Sang bước 3
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
