// Logic thuần Dart tính giờ uống thuốc neo theo bữa ăn/giấc ngủ, dựng Reminder và xuất báo cáo người thân.

import '../entities/completion_log.dart';
import '../entities/medication_item.dart';
import '../entities/reminder.dart';
import '../entities/user_settings.dart';
import 'sleep_planner.dart';

class MedicationPlanner {
  const MedicationPlanner._();

  /// Tính giờ uống thuốc động dựa trên mốc bữa ăn (slotIndex: 0=sáng, 1=trưa, 2=tối)
  /// hoặc giờ đi ngủ / thức dậy từ [UserSettings].
  static ClockTime computeAnchoredTime({
    required MedicationMealTiming timing,
    required UserSettings settings,
    required ClockTime fallback,
    int slotIndex = 0,
  }) {
    final mealTime = _mealTimeForSlot(settings, slotIndex);
    switch (timing) {
      case MedicationMealTiming.beforeMeal30m:
        return mealTime.subtractMinutes(30);
      case MedicationMealTiming.withMeal:
        return mealTime;
      case MedicationMealTiming.afterMeal30m:
        return mealTime.addMinutes(30);
      case MedicationMealTiming.emptyStomach:
        return ClockTime.parse(settings.wakeTime).addMinutes(10);
      case MedicationMealTiming.beforeSleep:
        final sleepPlan = SleepPlanner.calculate(
          wakeTime: ClockTime.parse(settings.wakeTime),
          sleepHours: settings.sleepHours,
          fallAsleepBufferMin: settings.fallAsleepBufferMin,
          dinnerCutoffHours: settings.dinnerCutoffHours,
          caffeineCutoffHours: settings.caffeineCutoffHours,
          windDownMin: settings.windDownMin,
        );
        return sleepPlan.bedtime.subtractMinutes(15);
      case MedicationMealTiming.fixedTime:
        return fallback;
    }
  }

  static ClockTime _mealTimeForSlot(UserSettings settings, int slotIndex) {
    if (slotIndex == 1) {
      return ClockTime.parse(settings.lunchTime);
    }
    if (slotIndex >= 2) {
      return ClockTime.parse(settings.dinnerTime);
    }
    return ClockTime.parse(settings.breakfastTime);
  }

  /// Tạo danh sách tất cả [ClockTime] theo lịch cho [MedicationItem] để hiển thị trong tủ thuốc.
  static List<ClockTime> computeAllAnchoredTimes(
    MedicationItem item,
    UserSettings settings,
  ) {
    final fallback = ClockTime(item.hour, item.minute);
    if (_isSingleSlotTiming(item.mealTiming)) {
      return [
        computeAnchoredTime(
          timing: item.mealTiming,
          settings: settings,
          fallback: fallback,
          slotIndex: item.activeSlotIndices.first,
        ),
      ];
    }
    return [
      for (final slotIndex in item.activeSlotIndices)
        computeAnchoredTime(
          timing: item.mealTiming,
          settings: settings,
          fallback: fallback,
          slotIndex: slotIndex,
        ),
    ];
  }

  static bool _isSingleSlotTiming(MedicationMealTiming timing) {
    return timing == MedicationMealTiming.fixedTime ||
        timing == MedicationMealTiming.emptyStomach ||
        timing == MedicationMealTiming.beforeSleep;
  }

  static String _slotLabel(int slotIndex) {
    if (slotIndex == 1) return 'Trưa';
    if (slotIndex >= 2) return 'Tối';
    return 'Sáng';
  }

  /// Tạo danh sách [Reminder] cho toàn bộ các cử uống trong ngày của [MedicationItem].
  static List<Reminder> buildRemindersFromMedication(
    MedicationItem item,
    UserSettings settings,
  ) {
    final slots = item.activeSlotIndices;
    if (_isSingleSlotTiming(item.mealTiming)) {
      return [
        buildReminderFromMedication(
          item,
          settings,
          slotIndex: slots.first,
        ),
      ];
    }
    final includeSlotLabel = slots.length > 1;
    return [
      for (final slotIndex in slots)
        buildReminderFromMedication(
          item,
          settings,
          slotIndex: slotIndex,
          slotLabel: includeSlotLabel ? _slotLabel(slotIndex) : null,
        ),
    ];
  }

  /// Tạo [Reminder] liên kết với [MedicationItem] để hiển thị trên lịch và đặt thông báo ưu tiên cao nhất.
  static Reminder buildReminderFromMedication(
    MedicationItem item,
    UserSettings settings, {
    int slotIndex = 0,
    String? slotLabel,
  }) {
    final anchored = computeAnchoredTime(
      timing: item.mealTiming,
      settings: settings,
      fallback: ClockTime(item.hour, item.minute),
      slotIndex: slotIndex,
    );

    final noteLines = <String>[
      '[${item.mealTiming.shortBadge}] ${item.dosageText} · ${item.form.displayName} (${item.pillColor.label})',
    ];
    if (item.requiresAdultConfirm) {
      noteLines.add('Cần người lớn xác nhận trước khi uống.');
    }
    if (item.doctorNote != null && item.doctorNote!.trim().isNotEmpty) {
      noteLines.add('Ghi chú bác sĩ: ${item.doctorNote!.trim()}');
    }

    final normalizedName = item.name.trim();
    final baseTitle = normalizedName.toLowerCase().startsWith('uống')
        ? normalizedName
        : 'Uống thuốc: $normalizedName';
    final title =
        slotLabel != null ? '$baseTitle ($slotLabel)' : baseTitle;

    return Reminder(
      title: title,
      note: noteLines.join('\n'),
      category: ReminderCategory.medication,
      isRoutine: true,
      priority: 1,
      hour: anchored.hour,
      minute: anchored.minute,
      repeat: item.repeat,
      weekdaysMask: item.weekdaysMask,
      enabled: item.enabled,
      createdAt: item.createdAt,
      medicationId: item.id,
      mealTiming: item.mealTiming.name,
    );
  }

  /// Định dạng tin nhắn tổng kết sức khỏe trong ngày (tiếng Việt) để chia sẻ qua Zalo / iMessage / SMS.
  static String formatCaregiverDailySummary({
    required DateTime date,
    required List<Reminder> dayReminders,
    required Map<int, CompletionStatus> logs,
    required List<MedicationItem> lowStockMeds,
  }) {
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final yyyy = date.year.toString().padLeft(4, '0');

    final enabledReminders = dayReminders.where((r) => r.enabled).toList();
    final totalDone = enabledReminders
        .where((r) => r.id != null && logs[r.id] == CompletionStatus.done)
        .length;

    final medReminders = enabledReminders
        .where((r) => r.category == ReminderCategory.medication)
        .toList()
      ..sort((a, b) {
        final h = a.hour.compareTo(b.hour);
        return h != 0 ? h : a.minute.compareTo(b.minute);
      });

    final buf = StringBuffer()
      ..writeln('📋 Báo cáo sinh hoạt & uống thuốc ngày $dd/$mm/$yyyy')
      ..writeln(
        'Tổng tiến độ: $totalDone/${enabledReminders.length} mục đã hoàn thành.',
      );

    if (medReminders.isNotEmpty) {
      buf.writeln();
      buf.writeln('💊 Lịch uống thuốc:');
      for (final med in medReminders) {
        final timeStr = ClockTime(med.hour, med.minute).format24h();
        final status = med.id != null ? logs[med.id] : null;
        final statusText = switch (status) {
          CompletionStatus.done => '✅ Đã uống',
          CompletionStatus.skipped => '⏭️ Bỏ qua',
          null => '⏳ Chưa uống',
        };
        buf.writeln('• $timeStr — ${med.title}: $statusText');
      }
    }

    if (lowStockMeds.isNotEmpty) {
      buf.writeln();
      buf.writeln('⚠️ Thuốc sắp hết (cần mua bổ sung):');
      for (final med in lowStockMeds) {
        final left = med.remainingDoses ?? 0;
        buf.writeln('• ${med.name} (${med.dosageText}): còn $left liều');
      }
    }

    buf.writeln();
    buf.write('Gửi từ ứng dụng Nhắc Nhở (100% ngoại tuyến).');
    return buf.toString();
  }
}
