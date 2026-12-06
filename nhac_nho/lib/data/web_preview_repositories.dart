// Kho lưu trữ trên RAM và scheduler giả lập chỉ dùng cho chế độ xem trước Web (kIsWeb).

import '../core/constants.dart';
import '../domain/entities/completion_log.dart';
import '../domain/entities/medication_item.dart';
import '../domain/entities/reminder.dart';
import '../domain/repositories/medication_repository.dart';
import '../domain/repositories/reminder_repository.dart';
import '../domain/services/notification_scheduler.dart';

class InMemoryReminderRepository implements ReminderRepository {
  final List<Reminder> _reminders = [];
  final List<CompletionLog> _logs = [];
  int _nextId = 1;
  int _nextLogId = 1;

  @override
  Future<int> insertReminder(Reminder reminder) async {
    final id = _nextId++;
    _reminders.add(reminder.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateReminder(Reminder reminder) async {
    final idx = _reminders.indexWhere((r) => r.id == reminder.id);
    if (idx != -1) _reminders[idx] = reminder;
  }

  @override
  Future<void> deleteReminder(int id) async {
    _reminders.removeWhere((r) => r.id == id);
    _logs.removeWhere((l) => l.reminderId == id);
  }

  @override
  Future<Reminder?> getReminderById(int id) async {
    for (final r in _reminders) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  Future<List<Reminder>> getAllReminders() async => List.unmodifiable(_reminders);

  @override
  Future<List<Reminder>> getRemindersForDate(
    DateTime date, {
    bool? isRoutine,
  }) async {
    return _reminders
        .where(
          (r) =>
              r.isScheduledForDate(date) &&
              (isRoutine == null || r.isRoutine == isRoutine),
        )
        .toList();
  }

  @override
  Future<void> replaceAllReminders(List<Reminder> reminders) async {
    _reminders.clear();
    _logs.clear();
    for (final r in reminders) {
      await insertReminder(r);
    }
  }

  @override
  Future<void> replaceRoutineReminders(List<Reminder> routines) async {
    _reminders.removeWhere(
      (r) => r.isRoutine && r.category != ReminderCategory.medication,
    );
    for (final r in routines) {
      await insertReminder(r.copyWith(isRoutine: true));
    }
  }

  @override
  Future<int> upsertCompletionLog(CompletionLog log) async {
    final idx = _logs.indexWhere(
      (l) => l.reminderId == log.reminderId && l.date == log.date,
    );
    if (idx != -1) {
      _logs[idx] = log.copyWith(id: _logs[idx].id);
      return _logs[idx].id ?? 0;
    }
    final id = _nextLogId++;
    _logs.add(log.copyWith(id: id));
    return id;
  }

  @override
  Future<List<CompletionLog>> getCompletionLogsByDate(String date) async {
    return _logs.where((l) => l.date == date).toList();
  }

  @override
  Future<List<CompletionLog>> getCompletionLogsInRange(
    String startDate,
    String endDate,
  ) async {
    return _logs
        .where(
          (l) => l.date.compareTo(startDate) >= 0 && l.date.compareTo(endDate) <= 0,
        )
        .toList();
  }

  @override
  Future<void> deleteCompletionLogForDate(int reminderId, String date) async {
    _logs.removeWhere((l) => l.reminderId == reminderId && l.date == date);
  }
}

class InMemoryMedicationRepository implements MedicationRepository {
  final List<MedicationItem> _items = [];
  int _nextId = 1;

  @override
  Future<List<MedicationItem>> getAll() async => List.unmodifiable(_items);

  @override
  Future<MedicationItem?> getById(int id) async {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<int> insert(MedicationItem item) async {
    final id = _nextId++;
    _items.add(item.copyWith(id: id));
    return id;
  }

  @override
  Future<void> update(MedicationItem item) async {
    final idx = _items.indexWhere((i) => i.id == item.id);
    if (idx != -1) _items[idx] = item;
  }

  @override
  Future<void> delete(int id) async {
    _items.removeWhere((i) => i.id == id);
  }

  @override
  Future<void> adjustStock(int id, int delta) async {
    final idx = _items.indexWhere((i) => i.id == id);
    if (idx == -1) return;
    final current = _items[idx].remainingDoses;
    if (current == null) return;
    final next = (current + delta).clamp(0, 99999);
    _items[idx] = _items[idx].copyWith(remainingDoses: next);
  }
}

class NoopWebNotificationScheduler implements NotificationScheduler {
  int _pending = 0;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<bool> canScheduleExactAlarms() async => true;

  @override
  Future<void> scheduleReminder(Reminder reminder) async {
    _pending++;
  }

  @override
  Future<void> cancelReminder(int reminderId) async {}

  @override
  Future<void> rescheduleAll(List<Reminder> reminders) async {
    _pending = reminders.where((r) => r.enabled).length;
  }

  @override
  Future<void> scheduleSnooze({
    required int reminderId,
    required String title,
    String? body,
    required String categoryId,
    Duration delay = const Duration(minutes: 10),
  }) async {}

  @override
  Future<void> scheduleMedicationNagChain({
    required int reminderId,
    required String title,
    String? body,
    int intervalMinutes = AppLimits.medicationNagIntervalMinutes,
    int? repeatCount,
  }) async {}

  @override
  Future<void> cancelMedicationNagChain(int reminderId) async {}

  @override
  Future<int> getPendingNotificationsCount() async => _pending;

  @override
  Future<void> showInstantTestNotification({
    String? title,
    String? body,
    ReminderCategory? category,
  }) async {}
}
