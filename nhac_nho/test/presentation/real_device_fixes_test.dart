// Widget tests kiểm chứng các bản sửa lỗi thực tế trên thiết bị thật:
// 1. SmartPlannerSheet tự động lưu công việc đã gõ khi bấm "Tiếp tục" -> "Áp dụng lịch trình".
// 2. SleepPlannerScreen cập nhật thực đơn trực tiếp khi đổi DailyFocusMode và nhập mong muốn ăn uống.
// 3. SettingsScreen không còn hiển thị tường 9 bộ lịch mẫu gây rối mắt.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nhac_nho/application/providers.dart';
import 'package:nhac_nho/data/web_preview_repositories.dart';
import 'package:nhac_nho/presentation/screens/settings_screen.dart';
import 'package:nhac_nho/presentation/screens/sleep_planner_screen.dart';
import 'package:nhac_nho/presentation/screens/smart_planner_sheet.dart';
import 'package:nhac_nho/presentation/theme/app_theme.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi');
  });

  testWidgets(
    'SmartPlannerSheet tự động lưu công việc đã nhập khi bấm Tiếp tục -> Áp dụng lịch trình',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final reminderRepo = InMemoryReminderRepository();
      final medRepo = InMemoryMedicationRepository();
      final scheduler = NoopWebNotificationScheduler();

      bool? sheetResult;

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
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: FilledButton(
                    onPressed: () async {
                      sheetResult = await SmartPlannerSheet.show(context);
                    },
                    child: const Text('Mở trợ lý'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mở trợ lý'));
      await tester.pumpAndSettle();

      // Bước 1: không còn bộ lịch mẫu nhanh, có ô nhập mong muốn ăn uống
      expect(find.text('Gợi ý khởi tạo nhanh (tuỳ chọn)'), findsNothing);
      expect(
        find.byKey(const Key('smart_planner_food_desire_field')),
        findsOneWidget,
      );

      // Sang Bước 2
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();

      // Nhập tên công việc nhưng KHÔNG bấm nút "Thêm vào danh sách hôm nay"
      final taskField = find.byKey(const Key('smart_planner_task_title_field'));
      await tester.ensureVisible(taskField);
      await tester.enterText(taskField, 'Hoàn thành báo cáo quý 4');
      await tester.pumpAndSettle();

      // Bấm "Tiếp tục" -> tự động commit công việc sang Bước 3 xem trước
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();

      expect(find.text('Hoàn thành báo cáo quý 4'), findsWidgets);

      // Bấm "Áp dụng lịch trình" -> lưu vào ReminderController và trả về true
      await tester.tap(find.text('Áp dụng lịch trình'));
      await tester.pumpAndSettle();

      expect(sheetResult, isTrue);
      final savedReminders = await reminderRepo.getAllReminders();
      expect(
        savedReminders.any((r) => r.title == 'Hoàn thành báo cáo quý 4'),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SleepPlannerScreen hiển thị ô mong muốn ăn uống và cập nhật thực đơn khi đổi DailyFocusMode hoặc nhập phở bún',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SleepPlannerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();

      final desireField = find.byKey(const Key('custom_food_desire_field'));
      expect(desireField, findsOneWidget);
      expect(find.byKey(const Key('food_allergies_field')), findsOneWidget);

      // Đổi DailyFocusMode sang "Êm bụng / Dễ tiêu"
      final digestiveChip = find.text('Êm bụng / Dễ tiêu');
      await tester.scrollUntilVisible(
        digestiveChip,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(digestiveChip);
      await tester.pumpAndSettle();

      // Nhập mong muốn ăn món nước nóng phở bún
      await tester.scrollUntilVisible(
        desireField,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(desireField, 'thích món nước nóng phở bún');
      await tester.pumpAndSettle();

      // Cuộn xuống phần thực đơn cá nhân hóa kiểm tra có nút Đổi món và ghi chú theo mong muốn
      final swapButton = find.text('Đổi món');
      await tester.scrollUntilVisible(
        swapButton,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(swapButton, findsWidgets);
      expect(
        find.textContaining('thích món nước nóng phở bún'),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SettingsScreen gọn gàng và không hiển thị tường 9 bộ lịch mẫu',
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
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bộ lịch mẫu (Presets)'), findsNothing);
      expect(
        find.text('Bộ lịch mẫu theo đối tượng (9 Presets)'),
        findsNothing,
      );
      expect(find.text('Chọn mẫu Học sinh / Sinh viên'), findsNothing);
      expect(
        find.byKey(const Key('settings_reopen_onboarding')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
