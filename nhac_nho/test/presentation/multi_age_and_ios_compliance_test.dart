// Widget tests cho giao diện đa lứa tuổi (Senior Easy, Kids Fun), Tủ thuốc,
// tuân thủ App Store iOS (ẩn hướng dẫn Android) và bố cục Responsive iPad.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nhac_nho/application/providers.dart';
import 'package:nhac_nho/core/constants.dart';
import 'package:nhac_nho/domain/entities/body_profile.dart';
import 'package:nhac_nho/domain/entities/medication_item.dart';
import 'package:nhac_nho/domain/entities/reminder.dart';
import 'package:nhac_nho/domain/entities/user_settings.dart';
import 'package:nhac_nho/domain/repositories/medication_repository.dart';
import 'package:nhac_nho/domain/repositories/reminder_repository.dart';
import 'package:nhac_nho/domain/repositories/settings_repository.dart';
import 'package:nhac_nho/domain/services/notification_scheduler.dart';
import 'package:nhac_nho/presentation/router.dart';
import 'package:nhac_nho/presentation/screens/home_screen.dart';
import 'package:nhac_nho/presentation/screens/medication_cabinet_screen.dart';
import 'package:nhac_nho/presentation/screens/settings_screen.dart';
import 'package:nhac_nho/presentation/screens/stats_screen.dart';
import 'package:nhac_nho/presentation/theme/app_theme.dart';
import 'package:nhac_nho/presentation/widgets/pill_visual_badge.dart';

class MockReminderRepository extends Mock implements ReminderRepository {}

class MockMedicationRepository extends Mock implements MedicationRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockNotificationScheduler extends Mock implements NotificationScheduler {}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi');
  });

  const sampleLowStockMed = MedicationItem(
    id: 10,
    name: 'Amlodipin 5mg',
    dosageText: '1 viên',
    form: MedicationForm.tablet,
    pillColor: PillColor.coral,
    mealTiming: MedicationMealTiming.afterMeal30m,
    hour: 7,
    minute: 30,
    remainingDoses: 3,
    lowStockThreshold: 5,
    doctorNote: 'Uống đều mỗi sáng sau ăn 30 phút.',
    createdAt: '2026-11-17T00:00:00Z',
  );

  final sampleReminders = [
    const Reminder(
      id: 1,
      title: 'Uống thuốc: Amlodipin 5mg (1 viên)',
      note: 'Sau ăn 30 phút · Viên hồng cam',
      category: ReminderCategory.medication,
      isRoutine: true,
      priority: 1,
      hour: 7,
      minute: 30,
      repeat: RepeatType.daily,
      medicationId: 10,
      createdAt: '2026-11-17T00:00:00Z',
    ),
    const Reminder(
      id: 2,
      title: 'Bữa sáng ấm bụng dễ tiêu',
      note: 'Cháo thịt bằm hoặc phở gà ít béo.',
      category: ReminderCategory.meal,
      isRoutine: true,
      hour: 7,
      minute: 0,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T00:00:00Z',
    ),
    const Reminder(
      id: 3,
      title: 'Đọc sách 20 phút cùng gia đình',
      note: 'Hoàn thành để nhận ngôi sao thưởng!',
      category: ReminderCategory.task,
      isRoutine: false,
      priority: 1,
      hour: 19,
      minute: 30,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T00:00:00Z',
    ),
  ];

  Future<List<Override>> buildOverrides({
    required UserSettings settings,
    List<Reminder>? reminders,
    List<MedicationItem>? meds,
    DateTime? fixedNow,
  }) async {
    final reminderRepo = MockReminderRepository();
    final medRepo = MockMedicationRepository();
    final settingsRepo = MockSettingsRepository();
    final scheduler = MockNotificationScheduler();

    when(() => reminderRepo.getAllReminders())
        .thenAnswer((_) async => reminders ?? sampleReminders);
    when(() => reminderRepo.getCompletionLogsByDate(any()))
        .thenAnswer((_) async => []);
    when(() => reminderRepo.getCompletionLogsInRange(any(), any()))
        .thenAnswer((_) async => []);
    when(() => medRepo.getAll())
        .thenAnswer((_) async => meds ?? [sampleLowStockMed]);
    when(() => settingsRepo.getUserSettings())
        .thenAnswer((_) async => settings);
    when(() => settingsRepo.getBodyProfile())
        .thenAnswer((_) async => const BodyProfile());
    when(() => settingsRepo.hasCompletedOnboarding())
        .thenAnswer((_) async => true);
    when(() => scheduler.getPendingNotificationsCount())
        .thenAnswer((_) async => 3);
    when(() => scheduler.canScheduleExactAlarms())
        .thenAnswer((_) async => true);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    return [
      sharedPreferencesProvider.overrideWithValue(prefs),
      reminderRepositoryProvider.overrideWithValue(reminderRepo),
      medicationRepositoryProvider.overrideWithValue(medRepo),
      settingsRepositoryProvider.overrideWithValue(settingsRepo),
      notificationSchedulerProvider.overrideWithValue(scheduler),
      if (fixedNow != null) currentTimeProvider.overrideWithValue(() => fixedNow),
    ];
  }

  testWidgets(
    'Test 1: seniorEasy + textScaler = 2.0 hiển thị Hero Card, nút >= 56dp, Gửi báo cáo, không overflow',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final overrides = await buildOverrides(
        settings: const UserSettings(
          personaMode: ExperiencePersona.seniorEasy,
          caregiverNote: 'Mẹ nhớ uống thuốc sau ăn sáng nhé!',
        ),
        fixedNow: DateTime(2026, 12, 5, 7, 31),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.light(persona: ExperiencePersona.seniorEasy),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();

      expect(find.text('SẮP TỚI NGAY BÂY GIỜ'), findsOneWidget);
      expect(find.byType(PillVisualBadge), findsWidgets);

      final doneLabelFinder = find.text('ĐÃ UỐNG / ĐÃ XONG');
      expect(doneLabelFinder, findsOneWidget);
      final doneButtonFinder = find.ancestor(
        of: doneLabelFinder,
        matching: find.byType(FilledButton),
      );
      expect(doneButtonFinder, findsOneWidget);
      final doneButtonSize = tester.getSize(doneButtonFinder);
      expect(doneButtonSize.height, greaterThanOrEqualTo(56.0));

      final caregiverBtnFinder = find.text('Gửi báo cáo cho con cháu');
      await tester.scrollUntilVisible(
        caregiverBtnFinder,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(caregiverBtnFinder, findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Test 2: kidsFun + textScaler = 2.0 hiển thị Bảng Nhiệm Vụ Siêu Nhí và Bảng Sao Tuần không overflow',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final overrides = await buildOverrides(
        settings: const UserSettings(
          personaMode: ExperiencePersona.kidsFun,
        ),
        fixedNow: DateTime(2026, 12, 5, 8, 0),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.light(persona: ExperiencePersona.kidsFun),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bảng Nhiệm Vụ Siêu Nhí'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.light(persona: ExperiencePersona.kidsFun),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const StatsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Bảng Sao Tuần'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Test 3: MedicationCabinetScreen với tồn kho thấp (3 liều) và textScaler = 2.0 không overflow',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final overrides = await buildOverrides(
        settings: const UserSettings(),
        meds: const [sampleLowStockMed],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const MedicationCabinetScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PillVisualBadge), findsOneWidget);
      expect(find.textContaining('Sắp hết: còn 3 liều'), findsOneWidget);

      final refillFinder = find.text('+10 liều');
      await tester.scrollUntilVisible(
        refillFinder,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(refillFinder, findsOneWidget);

      final disclaimerFinder = find.text(HealthDisclaimer.medicationDisclaimer);
      await tester.scrollUntilVisible(
        disclaimerFinder,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(disclaimerFinder, findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Test 4: SettingsScreen trên iOS ẩn toàn bộ nội dung Android-only và hiển thị hướng dẫn iOS + nguồn khoa học',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      const permChannel =
          MethodChannel('flutter.baseflow.com/permissions/methods');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(permChannel, (call) async => 1);
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(permChannel, null);
        debugDefaultTargetPlatformOverride = null;
      });

      final overrides = await buildOverrides(
        settings: const UserSettings(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final listView = find.byType(ListView).first;

      // Cuộn dần qua toàn bộ SettingsScreen và kiểm tra không hề xuất hiện chuỗi Android-only
      final forbiddenAndroidStrings = [
        'Exact Alarm',
        'dontkillmyapp.com',
        'Samsung',
        'Xiaomi',
        'Tối ưu pin',
      ];

      bool foundIosGuidance = false;
      bool foundCitationsHeader = false;
      bool foundCitationTitle = false;

      for (var step = 0; step < 18; step++) {
        for (final forbidden in forbiddenAndroidStrings) {
          expect(
            find.textContaining(forbidden),
            findsNothing,
            reason: 'Không được hiển thị "$forbidden" trên iOS (App Store Guard)',
          );
        }

        if (find
            .textContaining('Hướng dẫn đảm bảo nhận nhắc nhở trên iOS')
            .evaluate()
            .isNotEmpty) {
          foundIosGuidance = true;
        }
        if (find
            .textContaining('Cơ sở Khoa học & Miễn trừ Y tế')
            .evaluate()
            .isNotEmpty) {
          foundCitationsHeader = true;
        }
        if (find
            .textContaining(HealthDisclaimer.references.first.title)
            .evaluate()
            .isNotEmpty) {
          foundCitationTitle = true;
        }

        await tester.drag(listView, const Offset(0, -350));
        await tester.pumpAndSettle();
      }

      expect(
        foundIosGuidance,
        isTrue,
        reason: 'Phải hiển thị hướng dẫn nhận thông báo trên iOS',
      );
      expect(
        foundCitationsHeader,
        isTrue,
        reason: 'Phải hiển thị mục Cơ sở Khoa học & Miễn trừ Y tế (Guideline 1.4.1)',
      );
      expect(
        foundCitationTitle,
        isTrue,
        reason: 'Phải hiển thị ít nhất một trích dẫn khoa học chuẩn Guideline 1.4.1',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Test 5: iPad Responsive (1024x768) dùng NavigationRail thay cho NavigationBar và không overflow',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final overrides = await buildOverrides(
        settings: const UserSettings(),
        fixedNow: DateTime(2026, 12, 5, 8, 0),
      );
      final router = createAppRouter(initialLocation: '/home');

      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
