// Unit test cho ReminderController với mocktail.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nhac_nho/application/providers.dart';
import 'package:nhac_nho/domain/entities/body_profile.dart';
import 'package:nhac_nho/domain/entities/completion_log.dart';
import 'package:nhac_nho/domain/entities/medication_item.dart';
import 'package:nhac_nho/domain/entities/preset_profile.dart';
import 'package:nhac_nho/domain/entities/reminder.dart';
import 'package:nhac_nho/domain/entities/user_settings.dart';
import 'package:nhac_nho/domain/entities/user_task_input.dart';
import 'package:nhac_nho/domain/logic/adaptive_food_catalog.dart';
import 'package:nhac_nho/domain/logic/universal_day_scheduler.dart';
import 'package:nhac_nho/domain/repositories/medication_repository.dart';
import 'package:nhac_nho/domain/repositories/reminder_repository.dart';
import 'package:nhac_nho/domain/repositories/settings_repository.dart';
import 'package:nhac_nho/domain/services/notification_scheduler.dart';

class MockReminderRepository extends Mock implements ReminderRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockNotificationScheduler extends Mock implements NotificationScheduler {}

class MockMedicationRepository extends Mock implements MedicationRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const Reminder(
        title: 'fallback',
        category: ReminderCategory.task,
        isRoutine: false,
        hour: 8,
        minute: 0,
        repeat: RepeatType.daily,
        createdAt: '2026-11-17T00:00:00Z',
      ),
    );
    registerFallbackValue(const UserSettings());
    registerFallbackValue(const BodyProfile());
    registerFallbackValue(
      const CompletionLog(
        reminderId: 1,
        date: '2026-11-17',
        status: CompletionStatus.done,
        completedAt: '2026-11-17T08:00:00Z',
      ),
    );
    registerFallbackValue(
      const MedicationItem(
        name: 'fallback med',
        dosageText: '1 viên',
        hour: 7,
        minute: 30,
        createdAt: '2026-11-17T00:00:00Z',
      ),
    );
  });

  late MockReminderRepository reminderRepo;
  late MockSettingsRepository settingsRepo;
  late MockNotificationScheduler scheduler;
  late ProviderContainer container;

  setUp(() {
    reminderRepo = MockReminderRepository();
    settingsRepo = MockSettingsRepository();
    scheduler = MockNotificationScheduler();

    when(() => reminderRepo.getAllReminders()).thenAnswer((_) async => []);
    when(() => reminderRepo.getCompletionLogsByDate(any()))
        .thenAnswer((_) async => []);
    when(() => reminderRepo.getCompletionLogsInRange(any(), any()))
        .thenAnswer((_) async => []);
    when(() => reminderRepo.insertReminder(any())).thenAnswer((_) async => 1);
    when(() => reminderRepo.deleteReminder(any())).thenAnswer((_) async {});
    when(() => reminderRepo.replaceAllReminders(any()))
        .thenAnswer((_) async {});
    when(() => reminderRepo.replaceRoutineReminders(any()))
        .thenAnswer((_) async {});
    when(() => reminderRepo.updateReminder(any())).thenAnswer((_) async {});
    when(() => reminderRepo.upsertCompletionLog(any()))
        .thenAnswer((_) async => 1);

    when(() => settingsRepo.getUserSettings())
        .thenAnswer((_) async => const UserSettings());
    when(() => settingsRepo.saveUserSettings(any())).thenAnswer((_) async {});
    when(() => settingsRepo.getBodyProfile())
        .thenAnswer((_) async => const BodyProfile());
    when(() => settingsRepo.saveBodyProfile(any())).thenAnswer((_) async {});
    when(() => settingsRepo.hasCompletedOnboarding())
        .thenAnswer((_) async => false);
    when(() => settingsRepo.setOnboardingCompleted(any()))
        .thenAnswer((_) async {});

    when(() => scheduler.requestPermissions()).thenAnswer((_) async => true);
    when(() => scheduler.rescheduleAll(any())).thenAnswer((_) async {});
    when(() => scheduler.cancelReminder(any())).thenAnswer((_) async {});
    when(() => scheduler.cancelMedicationNagChain(any()))
        .thenAnswer((_) async {});
    when(
      () => scheduler.scheduleMedicationNagChain(
        reminderId: any(named: 'reminderId'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        intervalMinutes: any(named: 'intervalMinutes'),
        repeatCount: any(named: 'repeatCount'),
      ),
    ).thenAnswer((_) async {});

    container = ProviderContainer(
      overrides: [
        reminderRepositoryProvider.overrideWithValue(reminderRepo),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        notificationSchedulerProvider.overrideWithValue(scheduler),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('addReminder xin quyền khi là nhắc đầu tiên và gọi rescheduleAll', () async {
    await container.read(reminderControllerProvider.future);
    final controller = container.read(reminderControllerProvider.notifier);

    const r = Reminder(
      title: 'Deep Work',
      category: ReminderCategory.task,
      isRoutine: false,
      hour: 8,
      minute: 30,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T08:00:00Z',
    );
    await controller.addReminder(r);

    verify(() => scheduler.requestPermissions()).called(1);
    verify(() => reminderRepo.insertReminder(r)).called(1);
    verify(() => settingsRepo.setOnboardingCompleted(true)).called(1);
    verify(() => scheduler.rescheduleAll(any())).called(1);
  });

  test('applyPreset lưu cài đặt, tạo bộ nhắc và rescheduleAll', () async {
    await container.read(reminderControllerProvider.future);
    final controller = container.read(reminderControllerProvider.notifier);

    await controller.applyPreset(PresetId.student);

    verify(() => scheduler.requestPermissions()).called(1);
    verify(() => settingsRepo.saveUserSettings(any())).called(1);
    verify(() => reminderRepo.replaceAllReminders(any())).called(1);
    verify(() => scheduler.rescheduleAll(any())).called(1);
  });

  test('deleteReminder hủy thông báo trước khi xóa DB và rescheduleAll', () async {
    await container.read(reminderControllerProvider.future);
    final controller = container.read(reminderControllerProvider.notifier);

    await controller.deleteReminder(42);

    verify(() => scheduler.cancelReminder(42)).called(1);
    verify(() => reminderRepo.deleteReminder(42)).called(1);
    verify(() => scheduler.rescheduleAll(any())).called(1);
  });

  test('applyUniversalDayPlan lưu hồ sơ, cập nhật thói quen & thêm việc mới', () async {
    await container.read(reminderControllerProvider.future);
    final controller = container.read(reminderControllerProvider.notifier);

    const settings = UserSettings();
    const profile = BodyProfile(dailyFocusMode: DailyFocusMode.brainFocus);
    final plan = UniversalDayScheduler.schedule(
      tasks: const [
        UserTaskInput(
          id: 't1',
          title: 'Viết đặc tả kỹ thuật',
          estimatedMinutes: 60,
          energyDemand: TaskEnergyDemand.highFocus,
        ),
      ],
      profile: profile,
      settings: settings,
    );

    await controller.applyUniversalDayPlan(
      plan: plan,
      settings: settings,
      profile: profile,
    );

    verify(() => settingsRepo.saveUserSettings(settings)).called(1);
    verify(() => settingsRepo.saveBodyProfile(profile)).called(1);
    verify(() => reminderRepo.replaceRoutineReminders(any())).called(1);
    verify(() => reminderRepo.insertReminder(any())).called(greaterThanOrEqualTo(1));
    verify(() => scheduler.rescheduleAll(any())).called(1);
  });

  test('swapMealReminderVariant cập nhật ghi chú món ăn mới và rescheduleAll', () async {
    await container.read(reminderControllerProvider.future);
    final controller = container.read(reminderControllerProvider.notifier);

    const mealReminder = Reminder(
      id: 10,
      title: 'Bữa trưa cân bằng',
      note: 'Món cũ',
      category: ReminderCategory.meal,
      isRoutine: true,
      hour: 12,
      minute: 0,
      repeat: RepeatType.daily,
      createdAt: '2026-11-18T00:00:00Z',
    );

    await controller.swapMealReminderVariant(
      reminder: mealReminder,
      profile: const BodyProfile(),
      nextVariantIndex: 1,
    );

    final captured = verify(() => reminderRepo.updateReminder(captureAny())).captured;
    final updated = captured.single as Reminder;
    expect(updated.note, isNot('Món cũ'));
    expect(AdaptiveFoodCatalog.parseFoodItemsFromNote(updated.note), isNotEmpty);
    verify(() => scheduler.rescheduleAll(any())).called(1);
  });

  test('yesterdayIncompleteTasksProvider lọc đúng việc chưa xong hôm qua', () async {
    final now = DateTime(2026, 11, 18, 9, 0);
    const unfinishedTask = Reminder(
      id: 101,
      title: 'Gửi báo cáo tuần',
      category: ReminderCategory.task,
      isRoutine: false,
      hour: 14,
      minute: 0,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T00:00:00Z',
    );
    const doneTask = Reminder(
      id: 102,
      title: 'Họp buổi sáng',
      category: ReminderCategory.task,
      isRoutine: false,
      hour: 9,
      minute: 0,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T00:00:00Z',
    );
    const routineItem = Reminder(
      id: 103,
      title: 'Uống nước',
      category: ReminderCategory.hydration,
      isRoutine: true,
      hour: 8,
      minute: 0,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T00:00:00Z',
    );

    when(() => reminderRepo.getAllReminders())
        .thenAnswer((_) async => [unfinishedTask, doneTask, routineItem]);
    when(() => reminderRepo.getCompletionLogsByDate('2026-11-17')).thenAnswer(
      (_) async => const [
        CompletionLog(
          id: 1,
          reminderId: 102,
          date: '2026-11-17',
          status: CompletionStatus.done,
          completedAt: '2026-11-17T09:30:00Z',
        ),
      ],
    );

    final rolloverContainer = ProviderContainer(
      overrides: [
        currentTimeProvider.overrideWithValue(() => now),
        reminderRepositoryProvider.overrideWithValue(reminderRepo),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        notificationSchedulerProvider.overrideWithValue(scheduler),
      ],
    );
    addTearDown(rolloverContainer.dispose);

    final result =
        await rolloverContainer.read(yesterdayIncompleteTasksProvider.future);
    expect(result.length, 1);
    expect(result.first.title, 'Gửi báo cáo tuần');
  });

  test('medicationListProvider tự tạo/cập nhật/xóa Reminder liên kết và markStatus trừ/hoàn liều', () async {
    final medRepo = MockMedicationRepository();
    when(() => medRepo.getAll()).thenAnswer((_) async => []);
    when(() => medRepo.insert(any())).thenAnswer((_) async => 55);
    when(() => medRepo.update(any())).thenAnswer((_) async {});
    when(() => medRepo.delete(any())).thenAnswer((_) async {});
    when(() => medRepo.adjustStock(any(), any())).thenAnswer((_) async {});
    when(() => reminderRepo.deleteCompletionLogForDate(any(), any()))
        .thenAnswer((_) async {});

    final medContainer = ProviderContainer(
      overrides: [
        reminderRepositoryProvider.overrideWithValue(reminderRepo),
        medicationRepositoryProvider.overrideWithValue(medRepo),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        notificationSchedulerProvider.overrideWithValue(scheduler),
      ],
    );
    addTearDown(medContainer.dispose);

    await medContainer.read(reminderControllerProvider.future);
    await medContainer.read(medicationListProvider.future);

    final medController = medContainer.read(medicationListProvider.notifier);
    const med = MedicationItem(
      name: 'Omega 3',
      dosageText: '1 viên',
      hour: 7,
      minute: 30,
      remainingDoses: 10,
      createdAt: '2026-11-18T06:00:00Z',
    );
    final newMedId = await medController.addMedication(med);
    expect(newMedId, 55);
    verify(() => medRepo.insert(med)).called(1);
    final insertedReminders =
        verify(() => reminderRepo.insertReminder(captureAny())).captured;
    final linked = insertedReminders.single as Reminder;
    expect(linked.category, ReminderCategory.medication);
    expect(linked.medicationId, 55);
    verify(() => scheduler.rescheduleAll(any())).called(greaterThanOrEqualTo(1));

    // Giả lập DB đã lưu reminder liên kết (id = 99, medicationId = 55)
    final savedLinked = linked.copyWith(id: 99);
    when(() => reminderRepo.getAllReminders())
        .thenAnswer((_) async => [savedLinked]);
    when(() => reminderRepo.getReminderById(99))
        .thenAnswer((_) async => savedLinked);

    final remController = medContainer.read(reminderControllerProvider.notifier);
    final targetDate = DateTime(2026, 11, 18);

    // Đánh dấu đã uống -> trừ 1 liều
    await remController.markStatusForDate(99, CompletionStatus.done, targetDate);
    verify(() => medRepo.adjustStock(55, -1)).called(1);

    // Bỏ đánh dấu đã uống -> hoàn lại +1 liều
    when(() => reminderRepo.getCompletionLogsByDate('2026-11-18')).thenAnswer(
      (_) async => const [
        CompletionLog(
          id: 1,
          reminderId: 99,
          date: '2026-11-18',
          status: CompletionStatus.done,
          completedAt: '2026-11-18T07:35:00Z',
        ),
      ],
    );
    await remController.markStatusForDate(99, CompletionStatus.done, targetDate);
    verify(() => medRepo.adjustStock(55, 1)).called(1);

    // Xóa thuốc -> xóa luôn reminder liên kết id=99
    await medController.deleteMedication(55);
    verify(() => reminderRepo.deleteReminder(99)).called(1);
    verify(() => medRepo.delete(55)).called(1);
  });

  test('State 1 & 2 trên ReminderController: Đã uống hủy nag chain hôm nay, Uống sau (5p) đặt nag chain 5 phút', () async {
    const medReminder = Reminder(
      id: 77,
      title: 'Paracetamol 500mg',
      note: 'Uống sau ăn no',
      category: ReminderCategory.medication,
      isRoutine: true,
      hour: 8,
      minute: 0,
      repeat: RepeatType.daily,
      createdAt: '2026-11-18T00:00:00Z',
    );
    when(() => reminderRepo.getAllReminders())
        .thenAnswer((_) async => [medReminder]);
    when(() => reminderRepo.getReminderById(77))
        .thenAnswer((_) async => medReminder);

    await container.read(reminderControllerProvider.future);
    final controller = container.read(reminderControllerProvider.notifier);

    // State 2: Uống sau (5p) -> gọi scheduleMedicationNagChain
    await controller.snoozeMedicationEvery5Min(medReminder);
    verify(
      () => scheduler.scheduleMedicationNagChain(
        reminderId: 77,
        title: 'Paracetamol 500mg',
        body: 'Uống sau ăn no',
      ),
    ).called(1);

    // State 1: Đã uống hôm nay -> gọi cancelMedicationNagChain
    await controller.markStatus(77, CompletionStatus.done);
    verify(() => scheduler.cancelMedicationNagChain(77)).called(1);
  });

  test('completeOnboardingWithPreset lưu settings/profile, cá nhân hóa preset và rescheduleAll', () async {
    await container.read(reminderControllerProvider.future);
    final controller = container.read(reminderControllerProvider.notifier);

    const customSettings = UserSettings(
      wakeTime: '07:00',
      sleepHours: 8.0,
      breakfastTime: '07:30',
      lunchTime: '12:30',
      afternoonSnackTime: '16:15',
      dinnerTime: '19:00',
      waterIntervalMin: 90,
    );
    const customProfile = BodyProfile(
      age: 26,
      heightCm: 170,
      weightKg: 65,
    );

    await controller.completeOnboardingWithPreset(
      presetId: PresetId.freelancer,
      settings: customSettings,
      profile: customProfile,
    );

    verify(() => scheduler.requestPermissions()).called(1);
    final savedSettings =
        verify(() => settingsRepo.saveUserSettings(captureAny())).captured.single
            as UserSettings;
    expect(savedSettings.selectedPreset, PresetId.freelancer.id);
    expect(savedSettings.breakfastTime, '07:30');
    verify(() => settingsRepo.saveBodyProfile(customProfile)).called(1);

    final replacedReminders = verify(
      () => reminderRepo.replaceAllReminders(captureAny()),
    ).captured.single as List<Reminder>;
    expect(replacedReminders, isNotEmpty);
    final breakfast = replacedReminders.firstWhere(
      (r) =>
          r.category == ReminderCategory.meal &&
          r.title.toLowerCase().contains('bữa sáng'),
    );
    expect(breakfast.hour, 7);
    expect(breakfast.minute, 30);

    verify(() => settingsRepo.setOnboardingCompleted(true)).called(1);
    verify(() => scheduler.rescheduleAll(any())).called(1);
  });

  test('completeOnboardingWithCustomSchedule tạo lịch cá nhân hóa không ép việc mẫu preset', () async {
    await container.read(reminderControllerProvider.future);
    final controller = container.read(reminderControllerProvider.notifier);

    const customSettings = UserSettings(
      wakeTime: '07:00',
      sleepHours: 8.0,
      breakfastTime: '07:40',
      lunchTime: '12:20',
      afternoonSnackTime: '16:10',
      dinnerTime: '19:00',
      waterIntervalMin: 90,
    );
    const customProfile = BodyProfile(
      age: 29,
      heightCm: 170,
      weightKg: 64,
      dailyFocusMode: DailyFocusMode.digestiveComfort,
      customFoodDesire: 'thích món nước nóng, phở bún',
      foodAllergies: 'tôm',
    );

    await controller.completeOnboardingWithCustomSchedule(
      settings: customSettings,
      profile: customProfile,
    );

    verify(() => scheduler.requestPermissions()).called(1);
    verify(() => settingsRepo.saveUserSettings(customSettings)).called(1);
    verify(() => settingsRepo.saveBodyProfile(customProfile)).called(1);
    verify(() => settingsRepo.setOnboardingCompleted(true)).called(1);
    verifyNever(() => reminderRepo.replaceAllReminders(any()));

    final replacedRoutines = verify(
      () => reminderRepo.replaceRoutineReminders(captureAny()),
    ).captured.single as List<Reminder>;

    expect(replacedRoutines, isNotEmpty);
    expect(
      replacedRoutines.any((r) => r.category == ReminderCategory.task || !r.isRoutine),
      isFalse,
      reason: 'Onboarding tùy chỉnh không được tạo việc mẫu preset ép buộc',
    );
    final breakfast = replacedRoutines.firstWhere(
      (r) =>
          r.category == ReminderCategory.meal &&
          r.title.toLowerCase().contains('bữa sáng'),
    );
    final lunch = replacedRoutines.firstWhere(
      (r) =>
          r.category == ReminderCategory.meal &&
          r.title.toLowerCase().contains('bữa trưa'),
    );
    final dinner = replacedRoutines.firstWhere(
      (r) =>
          r.category == ReminderCategory.meal &&
          r.title.toLowerCase().contains('bữa tối'),
    );
    expect(breakfast.hour, 7);
    expect(breakfast.minute, 40);
    expect(lunch.hour, 12);
    expect(lunch.minute, 20);
    expect(dinner.hour, 19);
    expect(dinner.minute, 0);

    verify(() => scheduler.rescheduleAll(any())).called(1);
  });

  test('MedicationListController đồng bộ nhiều Reminder theo mealSlotsMask khi thêm và cập nhật', () async {
    final medRepo = MockMedicationRepository();
    when(() => medRepo.getAll()).thenAnswer((_) async => []);
    when(() => medRepo.insert(any())).thenAnswer((_) async => 88);
    when(() => medRepo.update(any())).thenAnswer((_) async {});

    final medContainer = ProviderContainer(
      overrides: [
        reminderRepositoryProvider.overrideWithValue(reminderRepo),
        medicationRepositoryProvider.overrideWithValue(medRepo),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        notificationSchedulerProvider.overrideWithValue(scheduler),
      ],
    );
    addTearDown(medContainer.dispose);

    await medContainer.read(reminderControllerProvider.future);
    await medContainer.read(medicationListProvider.future);

    final medController = medContainer.read(medicationListProvider.notifier);
    const med = MedicationItem(
      name: 'Amlodipin',
      dosageText: '1 viên',
      mealTiming: MedicationMealTiming.afterMeal30m,
      hour: 7,
      minute: 30,
      mealSlotsMask: 5,
      createdAt: '2026-11-18T06:00:00Z',
    );
    await medController.addMedication(med);

    final addedCaptured =
        verify(() => reminderRepo.insertReminder(captureAny())).captured;
    expect(addedCaptured, hasLength(2));
    expect((addedCaptured[0] as Reminder).title, 'Uống thuốc: Amlodipin (Sáng)');
    expect((addedCaptured[1] as Reminder).title, 'Uống thuốc: Amlodipin (Tối)');

    // Cập nhật sang 3 cử Sáng + Trưa + Tối (mask = 7): xóa 2 reminder cũ, thêm 3 reminder mới
    final oldReminders = [
      (addedCaptured[0] as Reminder).copyWith(id: 201),
      (addedCaptured[1] as Reminder).copyWith(id: 202),
    ];
    when(() => reminderRepo.getAllReminders())
        .thenAnswer((_) async => oldReminders);

    await medController.updateMedication(
      med.copyWith(id: 88, mealSlotsMask: 7),
    );

    verify(() => reminderRepo.deleteReminder(201)).called(1);
    verify(() => reminderRepo.deleteReminder(202)).called(1);
    final updatedCaptured =
        verify(() => reminderRepo.insertReminder(captureAny())).captured;
    expect(updatedCaptured, hasLength(3));
    expect((updatedCaptured[0] as Reminder).title, 'Uống thuốc: Amlodipin (Sáng)');
    expect((updatedCaptured[1] as Reminder).title, 'Uống thuốc: Amlodipin (Trưa)');
    expect((updatedCaptured[2] as Reminder).title, 'Uống thuốc: Amlodipin (Tối)');
  });

  test('ReminderState.todayCompletedTimes lưu HH:mm cho các mục đã hoàn thành hôm nay', () async {
    when(() => reminderRepo.getCompletionLogsByDate(any())).thenAnswer(
      (_) async => const [
        CompletionLog(
          id: 1,
          reminderId: 10,
          date: '2026-11-18',
          status: CompletionStatus.done,
          completedAt: '2026-11-18T07:32:15.000',
        ),
        CompletionLog(
          id: 2,
          reminderId: 11,
          date: '2026-11-18',
          status: CompletionStatus.skipped,
          completedAt: '2026-11-18T08:00:00.000',
        ),
      ],
    );

    final state = await container.read(reminderControllerProvider.future);
    expect(state.todayCompletedTimes, {10: '07:32'});
  });
}
