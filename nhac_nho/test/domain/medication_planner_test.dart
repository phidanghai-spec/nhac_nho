// Unit test cho MedicationItem, MedicationPlanner và các preset cho trẻ em / người lớn tuổi.

import 'package:flutter_test/flutter_test.dart';
import 'package:nhac_nho/domain/entities/completion_log.dart';
import 'package:nhac_nho/domain/entities/medication_item.dart';
import 'package:nhac_nho/domain/entities/preset_profile.dart';
import 'package:nhac_nho/domain/entities/reminder.dart';
import 'package:nhac_nho/domain/entities/user_settings.dart';
import 'package:nhac_nho/domain/logic/medication_planner.dart';
import 'package:nhac_nho/domain/logic/sleep_planner.dart';
import 'package:nhac_nho/domain/logic/work_meal_guide.dart';

void main() {
  const defaultSettings = UserSettings(
    wakeTime: '06:30',
    sleepHours: 7.5,
    fallAsleepBufferMin: 15,
    breakfastTime: '07:00',
    lunchTime: '12:00',
    dinnerTime: '18:30',
  );

  group('MedicationPlanner.computeAnchoredTime', () {
    test('neo đúng trước bữa ăn 30 phút theo slot sáng/trưa/tối', () {
      expect(
        MedicationPlanner.computeAnchoredTime(
          timing: MedicationMealTiming.beforeMeal30m,
          settings: defaultSettings,
          fallback: const ClockTime(9, 0),
          slotIndex: 0,
        ),
        const ClockTime(6, 30),
      );
      expect(
        MedicationPlanner.computeAnchoredTime(
          timing: MedicationMealTiming.beforeMeal30m,
          settings: defaultSettings,
          fallback: const ClockTime(9, 0),
          slotIndex: 1,
        ),
        const ClockTime(11, 30),
      );
      expect(
        MedicationPlanner.computeAnchoredTime(
          timing: MedicationMealTiming.beforeMeal30m,
          settings: defaultSettings,
          fallback: const ClockTime(9, 0),
          slotIndex: 2,
        ),
        const ClockTime(18, 0),
      );
    });

    test('neo đúng trong bữa ăn và sau bữa ăn 30 phút', () {
      expect(
        MedicationPlanner.computeAnchoredTime(
          timing: MedicationMealTiming.withMeal,
          settings: defaultSettings,
          fallback: const ClockTime(9, 0),
          slotIndex: 1,
        ),
        const ClockTime(12, 0),
      );
      expect(
        MedicationPlanner.computeAnchoredTime(
          timing: MedicationMealTiming.afterMeal30m,
          settings: defaultSettings,
          fallback: const ClockTime(9, 0),
          slotIndex: 2,
        ),
        const ClockTime(19, 0),
      );
    });

    test('neo đúng lúc đói sáng sớm, trước khi đi ngủ và giờ cố định', () {
      // wakeTime 06:30 + 10m = 06:40
      expect(
        MedicationPlanner.computeAnchoredTime(
          timing: MedicationMealTiming.emptyStomach,
          settings: defaultSettings,
          fallback: const ClockTime(9, 0),
        ),
        const ClockTime(6, 40),
      );

      // wakeTime 06:30 - 7.5h - 15m = bedtime 22:45; beforeSleep = 22:45 - 15m = 22:30
      expect(
        MedicationPlanner.computeAnchoredTime(
          timing: MedicationMealTiming.beforeSleep,
          settings: defaultSettings,
          fallback: const ClockTime(9, 0),
        ),
        const ClockTime(22, 30),
      );

      // fixedTime giữ nguyên fallback
      expect(
        MedicationPlanner.computeAnchoredTime(
          timing: MedicationMealTiming.fixedTime,
          settings: defaultSettings,
          fallback: const ClockTime(14, 15),
        ),
        const ClockTime(14, 15),
      );
    });
  });

  group('MedicationPlanner.buildReminderFromMedication', () {
    test('tạo Reminder chuẩn với category medication, priority 1 và ghi chú chi tiết', () {
      const med = MedicationItem(
        id: 7,
        name: 'Amlodipine 5mg',
        dosageText: '1 viên',
        form: MedicationForm.tablet,
        pillColor: PillColor.white,
        mealTiming: MedicationMealTiming.afterMeal30m,
        hour: 8,
        minute: 0,
        doctorNote: 'Đo huyết áp trước khi uống',
        requiresAdultConfirm: true,
        createdAt: '2026-11-18T06:00:00.000Z',
      );

      final reminder = MedicationPlanner.buildReminderFromMedication(
        med,
        defaultSettings,
      );

      expect(reminder.category, ReminderCategory.medication);
      expect(reminder.isRoutine, isTrue);
      expect(reminder.priority, 1);
      expect(reminder.medicationId, 7);
      expect(reminder.mealTiming, MedicationMealTiming.afterMeal30m.name);
      // breakfastTime 07:00 + 30m = 07:30
      expect(reminder.hour, 7);
      expect(reminder.minute, 30);
      expect(reminder.title, 'Uống thuốc: Amlodipine 5mg');
      expect(reminder.note, contains('SAU ĂN 30 PHÚT'));
      expect(reminder.note, contains('1 viên'));
      expect(reminder.note, contains('Viên nén'));
      expect(reminder.note, contains('Viên trắng'));
      expect(reminder.note, contains('Cần người lớn xác nhận'));
      expect(reminder.note, contains('Đo huyết áp trước khi uống'));
    });
  });

  group('MedicationPlanner multi-dose & computeAllAnchoredTimes', () {
    test('buildRemindersFromMedication tạo 2 Reminder cho Sáng + Tối (mealSlotsMask = 5)', () {
      const med = MedicationItem(
        id: 12,
        name: 'Amlodipin',
        dosageText: '1 viên',
        mealTiming: MedicationMealTiming.afterMeal30m,
        hour: 7,
        minute: 30,
        mealSlotsMask: 5,
        createdAt: '2026-11-18T06:00:00Z',
      );

      final reminders = MedicationPlanner.buildRemindersFromMedication(
        med,
        defaultSettings,
      );

      expect(reminders, hasLength(2));
      expect(reminders[0].title, 'Uống thuốc: Amlodipin (Sáng)');
      expect(reminders[0].hour, 7);
      expect(reminders[0].minute, 30);
      expect(reminders[1].title, 'Uống thuốc: Amlodipin (Tối)');
      expect(reminders[1].hour, 19);
      expect(reminders[1].minute, 0);
    });

    test('buildRemindersFromMedication giữ nguyên tiêu đề khi chỉ có 1 cử và chỉ tạo 1 Reminder cho fixedTime/beforeSleep/emptyStomach', () {
      const singleSlot = MedicationItem(
        id: 13,
        name: 'Vitamin D3',
        dosageText: '1 viên',
        mealTiming: MedicationMealTiming.withMeal,
        hour: 7,
        minute: 0,
        mealSlotsMask: 1,
        createdAt: '2026-11-18T06:00:00Z',
      );
      final singleResult = MedicationPlanner.buildRemindersFromMedication(
        singleSlot,
        defaultSettings,
      );
      expect(singleResult, hasLength(1));
      expect(singleResult.first.title, 'Uống thuốc: Vitamin D3');

      for (final timing in [
        MedicationMealTiming.fixedTime,
        MedicationMealTiming.emptyStomach,
        MedicationMealTiming.beforeSleep,
      ]) {
        final item = MedicationItem(
          id: 14,
          name: 'Thuốc đặc biệt',
          dosageText: '1 viên',
          mealTiming: timing,
          hour: 10,
          minute: 15,
          mealSlotsMask: 7,
          createdAt: '2026-11-18T06:00:00Z',
        );
        final res = MedicationPlanner.buildRemindersFromMedication(
          item,
          defaultSettings,
        );
        expect(res, hasLength(1));
        expect(res.first.title, 'Uống thuốc: Thuốc đặc biệt');
      }
    });

    test('computeAllAnchoredTimes trả về đầy đủ các giờ uống trong ngày', () {
      const medAll3 = MedicationItem(
        name: 'Kháng sinh',
        dosageText: '1 viên',
        mealTiming: MedicationMealTiming.beforeMeal30m,
        hour: 7,
        minute: 0,
        mealSlotsMask: 7,
        createdAt: '2026-11-18T06:00:00Z',
      );
      expect(
        MedicationPlanner.computeAllAnchoredTimes(medAll3, defaultSettings),
        const [
          ClockTime(6, 30),
          ClockTime(11, 30),
          ClockTime(18, 0),
        ],
      );

      const medSleep = MedicationItem(
        name: 'Magie',
        dosageText: '1 viên',
        mealTiming: MedicationMealTiming.beforeSleep,
        hour: 22,
        minute: 0,
        mealSlotsMask: 5,
        createdAt: '2026-11-18T06:00:00Z',
      );
      expect(
        MedicationPlanner.computeAllAnchoredTimes(medSleep, defaultSettings),
        const [ClockTime(22, 30)],
      );
    });
  });

  group('MedicationPlanner.formatCaregiverDailySummary', () {
    test('xuất báo cáo tiếng Việt đầy đủ trạng thái uống thuốc và cảnh báo sắp hết', () {
      const reminders = [
        Reminder(
          id: 1,
          title: 'Uống thuốc: Amlodipine 5mg',
          category: ReminderCategory.medication,
          isRoutine: true,
          priority: 1,
          hour: 7,
          minute: 30,
          repeat: RepeatType.daily,
          medicationId: 10,
          createdAt: '2026-11-18T06:00:00Z',
        ),
        Reminder(
          id: 2,
          title: 'Uống thuốc: Vitamin D3',
          category: ReminderCategory.medication,
          isRoutine: true,
          priority: 1,
          hour: 19,
          minute: 0,
          repeat: RepeatType.daily,
          medicationId: 11,
          createdAt: '2026-11-18T06:00:00Z',
        ),
        Reminder(
          id: 3,
          title: 'Bữa sáng',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 7,
          minute: 0,
          repeat: RepeatType.daily,
          createdAt: '2026-11-18T06:00:00Z',
        ),
      ];

      const lowStock = [
        MedicationItem(
          id: 10,
          name: 'Amlodipine 5mg',
          dosageText: '1 viên',
          hour: 7,
          minute: 30,
          remainingDoses: 3,
          lowStockThreshold: 5,
          createdAt: '2026-11-18T06:00:00Z',
        ),
      ];

      final summary = MedicationPlanner.formatCaregiverDailySummary(
        date: DateTime(2026, 11, 18),
        dayReminders: reminders,
        logs: const {
          1: CompletionStatus.done,
          3: CompletionStatus.done,
        },
        lowStockMeds: lowStock,
      );

      expect(summary, contains('18/11/2026'));
      expect(summary, contains('2/3'));
      expect(summary, contains('07:30'));
      expect(summary, contains('✅ Đã uống'));
      expect(summary, contains('19:00'));
      expect(summary, contains('⏳ Chưa uống'));
      expect(summary, contains('Thuốc sắp hết'));
      expect(summary, contains('Amlodipine 5mg'));
      expect(summary, contains('còn 3 liều'));
    });
  });

  group('MedicationItem & UserSettings serialization', () {
    test('MedicationItem isLowStock và round-trip map chính xác', () {
      const item = MedicationItem(
        id: 2,
        name: 'Siro Ho Thảo Dược',
        dosageText: '5ml',
        form: MedicationForm.syrup,
        pillColor: PillColor.amber,
        mealTiming: MedicationMealTiming.beforeSleep,
        hour: 21,
        minute: 0,
        remainingDoses: 4,
        lowStockThreshold: 5,
        requiresAdultConfirm: true,
        createdAt: '2026-11-18T06:00:00Z',
      );
      expect(item.isLowStock, isTrue);
      expect(MedicationItem.fromMap(item.toMap()), item);
    });

    test('MedicationItem activeSlotIndices và fromMap tương thích ngược không có mealSlotsMask', () {
      const maskZero = MedicationItem(
        name: 'Test',
        dosageText: '1 viên',
        hour: 7,
        minute: 0,
        mealSlotsMask: 0,
        createdAt: '2026-11-18T06:00:00Z',
      );
      expect(maskZero.activeSlotIndices, [0]);

      const maskMorningEvening = MedicationItem(
        name: 'Test',
        dosageText: '1 viên',
        hour: 7,
        minute: 0,
        mealSlotsMask: 5,
        createdAt: '2026-11-18T06:00:00Z',
      );
      expect(maskMorningEvening.activeSlotIndices, [0, 2]);

      final morningLegacy = MedicationItem.fromMap({
        'name': 'Thuốc sáng',
        'dosageText': '1 viên',
        'hour': 7,
        'minute': 30,
        'createdAt': '2026-11-18T06:00:00Z',
      });
      expect(morningLegacy.mealSlotsMask, 1);

      final lunchLegacy = MedicationItem.fromMap({
        'name': 'Thuốc trưa',
        'dosageText': '1 viên',
        'hour': 12,
        'minute': 0,
        'createdAt': '2026-11-18T06:00:00Z',
      });
      expect(lunchLegacy.mealSlotsMask, 2);

      final eveningLegacy = MedicationItem.fromMap({
        'name': 'Thuốc tối',
        'dosageText': '1 viên',
        'hour': 19,
        'minute': 0,
        'createdAt': '2026-11-18T06:00:00Z',
      });
      expect(eveningLegacy.mealSlotsMask, 4);
    });

    test('UserSettings tương thích ngược khi map cũ không có personaMode/parentPin/caregiverNote', () {
      final legacy = UserSettings.fromMap({
        'selectedPreset': 'office_coder',
        'wakeTime': '06:30',
        'sleepHours': 7.5,
      });
      expect(legacy.personaMode, ExperiencePersona.standard);
      expect(legacy.parentPin, isNull);
      expect(legacy.caregiverNote, isNull);

      final updated = legacy.copyWith(
        personaMode: ExperiencePersona.seniorEasy,
        parentPin: '1234',
        caregiverNote: 'Gọi con gái khi hết thuốc',
      );
      expect(UserSettings.fromMap(updated.toMap()), updated);
    });

    test('Preset người lớn tuổi và trẻ tiểu học có mẫu nhắc uống thuốc & đúng personaMode', () {
      final senior = WorkMealGuide.getPreset(PresetId.seniorHealth);
      expect(senior.defaultSettings.personaMode, ExperiencePersona.seniorEasy);
      expect(
        senior.reminders.any((r) => r.category == ReminderCategory.medication),
        isTrue,
      );

      final kidsPrimary = WorkMealGuide.getPreset(PresetId.kidsPrimary);
      expect(kidsPrimary.defaultSettings.personaMode, ExperiencePersona.kidsFun);
      expect(
        kidsPrimary.reminders.any((r) => r.category == ReminderCategory.medication),
        isTrue,
      );

      final kidsTeen = WorkMealGuide.getPreset(PresetId.kidsTeen);
      expect(kidsTeen.defaultSettings.sleepHours, 9.0);
      expect(kidsTeen.reminders, isNotEmpty);
    });
  });
}
