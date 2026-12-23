// Widget tests cho phiên bản Nhắc Thuốc (meds_only) dành cho người lớn tuổi,
// chọn nhiều cử uống thuốc trong ngày (mealSlotsMask), và router 3 tab.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nhac_nho/application/providers.dart';
import 'package:nhac_nho/domain/entities/body_profile.dart';
import 'package:nhac_nho/domain/entities/completion_log.dart';
import 'package:nhac_nho/domain/entities/medication_item.dart';
import 'package:nhac_nho/domain/entities/reminder.dart';
import 'package:nhac_nho/domain/entities/user_settings.dart';
import 'package:nhac_nho/domain/repositories/medication_repository.dart';
import 'package:nhac_nho/domain/repositories/reminder_repository.dart';
import 'package:nhac_nho/domain/repositories/settings_repository.dart';
import 'package:nhac_nho/domain/services/notification_scheduler.dart';
import 'package:nhac_nho/presentation/router.dart';
import 'package:nhac_nho/presentation/screens/meds_today_screen.dart';
import 'package:nhac_nho/presentation/theme/app_theme.dart';
import 'package:nhac_nho/presentation/widgets/medication_form_sheet.dart';

class MockReminderRepository extends Mock implements ReminderRepository {}

class MockMedicationRepository extends Mock implements MedicationRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockNotificationScheduler extends Mock implements NotificationScheduler {}

class FakeMedicationItem extends Fake implements MedicationItem {}

class FakeReminder extends Fake implements Reminder {}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi');
    registerFallbackValue(FakeMedicationItem());
    registerFallbackValue(FakeReminder());
  });

  Future<
      ({
        List<Override> overrides,
        MockMedicationRepository medRepo,
      })> buildOverrides({
    UserSettings settings =
        const UserSettings(personaMode: ExperiencePersona.seniorEasy),
    List<Reminder> reminders = const [],
    List<MedicationItem> meds = const [],
    List<CompletionLog> todayLogs = const [],
  }) async {
    final reminderRepo = MockReminderRepository();
    final medRepo = MockMedicationRepository();
    final settingsRepo = MockSettingsRepository();
    final scheduler = MockNotificationScheduler();

    when(() => reminderRepo.getAllReminders())
        .thenAnswer((_) async => reminders);
    when(() => reminderRepo.getCompletionLogsByDate(any()))
        .thenAnswer((_) async => todayLogs);
    when(() => reminderRepo.getCompletionLogsInRange(any(), any()))
        .thenAnswer((_) async => todayLogs);
    when(() => reminderRepo.insertReminder(any())).thenAnswer((_) async => 101);
    when(() => medRepo.getAll()).thenAnswer((_) async => meds);
    when(() => medRepo.insert(any())).thenAnswer((_) async => 55);
    when(() => settingsRepo.getUserSettings())
        .thenAnswer((_) async => settings);
    when(() => settingsRepo.getBodyProfile())
        .thenAnswer((_) async => const BodyProfile());
    when(() => settingsRepo.hasCompletedOnboarding())
        .thenAnswer((_) async => true);
    when(() => settingsRepo.setOnboardingCompleted(any()))
        .thenAnswer((_) async {});
    when(() => scheduler.rescheduleAll(any())).thenAnswer((_) async {});
    when(() => scheduler.requestPermissions()).thenAnswer((_) async => true);
    when(() => scheduler.canScheduleExactAlarms())
        .thenAnswer((_) async => true);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    return (
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        reminderRepositoryProvider.overrideWithValue(reminderRepo),
        medicationRepositoryProvider.overrideWithValue(medRepo),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        notificationSchedulerProvider.overrideWithValue(scheduler),
      ],
      medRepo: medRepo,
    );
  }

  testWidgets(
    'Test 1: MedsTodayScreen + textScaler = 2.0 hiển thị CỮ THUỐC SẮP TỚI, nút >= 56dp, ĐÃ UỐNG LÚC 07:32, không overflow',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      final todayKey =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      const medItem = MedicationItem(
        id: 10,
        name: 'Amlodipin 5mg',
        dosageText: '1 viên',
        form: MedicationForm.tablet,
        pillColor: PillColor.coral,
        mealTiming: MedicationMealTiming.afterMeal30m,
        hour: 7,
        minute: 30,
        mealSlotsMask: 5,
        remainingDoses: 12,
        doctorNote: 'Uống sau ăn sáng 30 phút.',
        createdAt: '2026-12-23T00:00:00Z',
      );

      const morningDoneReminder = Reminder(
        id: 1,
        title: 'Uống thuốc: Amlodipin 5mg (Sáng)',
        note: '[SAU ĂN 30 PHÚT] 1 viên · Viên nén',
        category: ReminderCategory.medication,
        isRoutine: true,
        priority: 1,
        hour: 7,
        minute: 30,
        repeat: RepeatType.daily,
        medicationId: 10,
        mealTiming: 'afterMeal30m',
        createdAt: '2026-12-23T00:00:00Z',
      );

      const eveningPendingReminder = Reminder(
        id: 2,
        title: 'Uống thuốc: Amlodipin 5mg (Tối)',
        note: '[SAU ĂN 30 PHÚT] 1 viên · Viên nén',
        category: ReminderCategory.medication,
        isRoutine: true,
        priority: 1,
        hour: 19,
        minute: 0,
        repeat: RepeatType.daily,
        medicationId: 10,
        mealTiming: 'afterMeal30m',
        createdAt: '2026-12-23T00:00:00Z',
      );

      final doneLog = CompletionLog(
        id: 1,
        reminderId: 1,
        date: todayKey,
        status: CompletionStatus.done,
        completedAt: '${todayKey}T07:32:00',
      );

      final setup = await buildOverrides(
        reminders: const [morningDoneReminder, eveningPendingReminder],
        meds: const [medItem],
        todayLogs: [doneLog],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: setup.overrides,
          child: MaterialApp(
            theme: AppTheme.light(persona: ExperiencePersona.seniorEasy),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const MedsTodayScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('CỮ THUỐC SẮP TỚI'), findsOneWidget);

      final doneBtnText = find.text('ĐÃ UỐNG ĐÚNG LIỀU');
      expect(doneBtnText, findsOneWidget);
      final doneBtnBox = tester.getRect(
        find.ancestor(
          of: doneBtnText,
          matching: find.byWidgetPredicate((w) => w is FilledButton),
        ),
      );
      expect(doneBtnBox.height, greaterThanOrEqualTo(56.0));

      await tester.scrollUntilVisible(
        find.text('ĐÃ UỐNG LÚC 07:32'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('ĐÃ UỐNG LÚC 07:32'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Test 2: MedicationFormSheet chọn Sáng + Tối lưu mealSlotsMask == 5 và hiển thị cả 2 giờ xem trước',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final setup = await buildOverrides();

      await tester.pumpWidget(
        ProviderScope(
          overrides: setup.overrides,
          child: MaterialApp(
            theme: AppTheme.light(persona: ExperiencePersona.seniorEasy),
            home: const Scaffold(
              body: MedicationFormSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Nhập tên thuốc.
      await tester.enterText(
        find.byType(TextFormField).first,
        'Metformin 500mg',
      );

      // Mặc định đã chọn Sáng (07:30); bấm thêm chip Tối (18:30 -> sau ăn 30p = 19:00).
      final eveningChip = find.text('Tối (18:30)');
      await tester.ensureVisible(eveningChip);
      await tester.tap(eveningChip);
      await tester.pumpAndSettle();

      // Kiểm tra preview hiển thị cả 2 giờ: 07:30 · 19:00.
      expect(find.text('Giờ nhắc dự kiến: 07:30 · 19:00'), findsOneWidget);

      // Bấm Lưu vào Tủ thuốc.
      final saveBtn = find.text('Lưu vào Tủ thuốc');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      final captured = verify(() => setup.medRepo.insert(captureAny())).captured;
      expect(captured, hasLength(1));
      final savedItem = captured.first as MedicationItem;
      expect(savedItem.name, 'Metformin 500mg');
      expect(savedItem.mealSlotsMask, 5);
    },
  );

  testWidgets(
    'Test 3: createAppRouter(medsOnlyOverride: true) hiển thị 3 tab Uống thuốc, Tủ thuốc, Cài đặt và không có /auth hay /onboarding',
    (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final setup = await buildOverrides();
      final router = createAppRouter(
        initialLocation: '/meds-today',
        medsOnlyOverride: true,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: setup.overrides,
          child: MaterialApp.router(
            theme: AppTheme.light(persona: ExperiencePersona.seniorEasy),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Uống thuốc'), findsOneWidget);
      expect(find.text('Tủ thuốc'), findsOneWidget);
      expect(find.text('Cài đặt'), findsOneWidget);
      expect(find.text('Hôm nay'), findsNothing);
      expect(find.text('Ngủ & Ăn'), findsNothing);
      expect(find.text('Báo cáo'), findsNothing);
      expect(find.text('Uống thuốc hôm nay'), findsOneWidget);
    },
  );
}
