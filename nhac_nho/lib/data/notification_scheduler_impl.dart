// Triển khai NotificationScheduler sử dụng flutter_local_notifications.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../core/constants.dart';
import '../../core/time_utils.dart';
import '../../domain/entities/completion_log.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/logic/habit_stats_calculator.dart';
import '../../domain/services/notification_scheduler.dart';
import 'db/app_database.dart';
import 'reminder_repository_impl.dart';

typedef TimezoneLookup = Future<String> Function();
typedef CompletionPersister = Future<void> Function(CompletionLog log);

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  final scheduler = NotificationSchedulerImpl();
  unawaited(scheduler.handleNotificationResponse(response));
}

class NotificationSchedulerImpl implements NotificationScheduler {
  NotificationSchedulerImpl({
    FlutterLocalNotificationsPlugin? plugin,
    TimezoneLookup? timezoneLookup,
    DateTime Function()? nowProvider,
    CompletionPersister? completionPersister,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _timezoneLookup = timezoneLookup ?? _defaultTimezoneLookup,
        _nowProvider = nowProvider ?? DateTime.now,
        _completionPersister = completionPersister ?? _defaultPersistCompletion;

  static const String snoozeActionId = 'snooze_10m';
  static const String snooze5mActionId = 'snooze_5m';
  static const String markDoneActionId = 'mark_done';
  static const String iosReminderCategoryId = 'nhac_nho_reminder';
  static const String iosMedicationCategoryId = 'nhac_nho_medication';
  static const String voicePreviewChannelName =
      'com.phidang.nhac_nho/voice_preview';

  static const String _payloadBodySeparator = '\u001F';

  final FlutterLocalNotificationsPlugin _plugin;
  final TimezoneLookup _timezoneLookup;
  final DateTime Function() _nowProvider;
  final CompletionPersister _completionPersister;
  bool _initialized = false;

  static Future<String> _defaultTimezoneLookup() async {
    final info = await FlutterTimezone.getLocalTimezone();
    return info.identifier;
  }

  static Future<void> _defaultPersistCompletion(CompletionLog log) async {
    final db = AppDatabase();
    try {
      final repo = ReminderRepositoryImpl(db);
      await repo.upsertCompletionLog(log);
    } finally {
      await db.close();
    }
  }

  bool get _isApplePlatform =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  Future<void> _refreshTimezone() async {
    try {
      final zoneName = await _timezoneLookup();
      tz.setLocalLocation(tz.getLocation(zoneName));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
    }
  }

  @override
  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    await _refreshTimezone();

    const androidInit = AndroidInitializationSettings('ic_notification');
    final iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        DarwinNotificationCategory(
          iosReminderCategoryId,
          actions: [
            DarwinNotificationAction.plain(
              markDoneActionId,
              'Đã xong / Đã uống',
            ),
            DarwinNotificationAction.plain(
              snoozeActionId,
              'Hoãn 10 phút',
            ),
          ],
        ),
        DarwinNotificationCategory(
          iosMedicationCategoryId,
          actions: [
            DarwinNotificationAction.plain(
              markDoneActionId,
              'Đã uống xong',
            ),
            DarwinNotificationAction.plain(
              snooze5mActionId,
              'Uống sau (mỗi 5p)',
            ),
          ],
        ),
      ],
    );

    await _plugin.initialize(
      settings: InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await _createChannels(androidPlugin);
    }

    _initialized = true;
  }

  Future<void> _createChannels(
    AndroidFlutterLocalNotificationsPlugin androidPlugin,
  ) async {
    const channels = [
      AndroidNotificationChannel(
        NotificationChannelConfig.taskId,
        NotificationChannelConfig.taskName,
        description: NotificationChannelConfig.taskDescription,
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        NotificationChannelConfig.mealId,
        NotificationChannelConfig.mealName,
        description: NotificationChannelConfig.mealDescription,
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        NotificationChannelConfig.hydrationId,
        NotificationChannelConfig.hydrationName,
        description: NotificationChannelConfig.hydrationDescription,
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        NotificationChannelConfig.sleepId,
        NotificationChannelConfig.sleepName,
        description: NotificationChannelConfig.sleepDescription,
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        NotificationChannelConfig.medicationId,
        NotificationChannelConfig.medicationName,
        description: NotificationChannelConfig.medicationDescription,
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(
          NotificationChannelConfig.medicationSoundRaw,
        ),
      ),
    ];

    for (final channel in channels) {
      await androidPlugin.createNotificationChannel(channel);
    }
  }

  void _onNotificationResponse(NotificationResponse response) {
    unawaited(handleNotificationResponse(response));
  }

  @visibleForTesting
  Future<void> handleNotificationResponse(NotificationResponse response) async {
    final actionId = response.actionId;
    if (actionId != markDoneActionId &&
        actionId != snooze5mActionId &&
        actionId != snoozeActionId) {
      return;
    }

    final payload = response.payload ?? '';
    if (!payload.startsWith('reminder:')) return;
    final parts = payload.split(':');
    if (parts.length < 4) return;
    final reminderId = int.tryParse(parts[1]);
    final categoryId = parts[2];
    final rest = parts.sublist(3).join(':');
    final segments = rest.split(_payloadBodySeparator);
    final title = segments.first;
    final body = segments.length > 1
        ? segments.sublist(1).join(_payloadBodySeparator)
        : null;
    if (reminderId == null) return;

    if (actionId == markDoneActionId) {
      try {
        await cancelMedicationNagChain(reminderId);
      } catch (_) {}
      try {
        final now = _nowProvider();
        final todayKey = HabitStatsCalculator.formatDateKey(now);
        await _completionPersister(
          CompletionLog(
            reminderId: reminderId,
            date: todayKey,
            status: CompletionStatus.done,
            completedAt: now.toIso8601String(),
          ),
        );
      } catch (_) {}
      return;
    }

    if (actionId == snooze5mActionId) {
      try {
        await scheduleMedicationNagChain(
          reminderId: reminderId,
          title: title,
          body: body,
        );
      } catch (_) {}
      return;
    }

    if (actionId == snoozeActionId) {
      try {
        await scheduleSnooze(
          reminderId: reminderId,
          title: title,
          body: 'Đã hoãn 10 phút',
          categoryId: categoryId,
        );
      } catch (_) {}
    }
  }

  @override
  Future<bool> requestPermissions() async {
    await init();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (_) {
      return false;
    }
    return true;
  }

  @override
  Future<bool> canScheduleExactAlarms() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return (await androidPlugin?.canScheduleExactNotifications()) ?? false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  String _buildPayload({
    required int reminderId,
    required String categoryId,
    required String title,
    String? body,
  }) {
    if (body != null && body.trim().isNotEmpty) {
      return 'reminder:$reminderId:$categoryId:$title$_payloadBodySeparator${body.trim()}';
    }
    return 'reminder:$reminderId:$categoryId:$title';
  }

  String _titleForEntry(ScheduledNotificationSpec entry) {
    final reminder = entry.reminder;
    if (reminder.category != ReminderCategory.medication) {
      return reminder.title;
    }
    if (entry.isNagFollowUp && entry.nagIndex != null) {
      return 'Uống thuốc! Uống thuốc! — ${reminder.title} (Nhắc lần ${entry.nagIndex})';
    }
    return 'Uống thuốc! Uống thuốc! — ${reminder.title}';
  }

  String _bodyForEntry(ScheduledNotificationSpec entry) {
    final reminder = entry.reminder;
    final hasNote = reminder.note != null && reminder.note!.trim().isNotEmpty;
    if (reminder.category != ReminderCategory.medication) {
      return hasNote ? reminder.note! : 'Đã đến giờ: ${reminder.title}';
    }
    final baseNote = hasNote
        ? reminder.note!.trim()
        : 'Đã đến giờ uống thuốc: ${reminder.title}';
    if (entry.isNagFollowUp && entry.nagIndex != null) {
      return '$baseNote (Nhắc lại lần ${entry.nagIndex} · mỗi ${AppLimits.medicationNagIntervalMinutes} phút)';
    }
    return baseNote;
  }

  @override
  Future<void> scheduleReminder(Reminder reminder) async {
    await init();
    final id = reminder.id;
    if (id == null) return;

    await cancelReminder(id);
    if (!reminder.enabled) return;

    final scheduleMode = await _resolveScheduleMode();
    final now = tz.TZDateTime.from(_nowProvider(), tz.local);
    final entries = buildScheduleEntries(reminder, now: now);

    for (final entry in entries) {
      await _zonedScheduleWithFallback(
        id: entry.notificationId,
        title: _titleForEntry(entry),
        body: _bodyForEntry(entry),
        scheduledDate: entry.scheduledDate,
        notificationDetails: _detailsForCategory(reminder.category.name),
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: entry.matchComponents,
        payload: _buildPayload(
          reminderId: id,
          categoryId: reminder.category.name,
          title: reminder.title,
          body: reminder.category == ReminderCategory.medication
              ? reminder.note
              : null,
        ),
      );
    }
  }

  @override
  Future<void> cancelReminder(int reminderId) async {
    for (var slot = 0; slot < AppLimits.slotsPerReminder; slot++) {
      await _plugin.cancel(
        id: TimeUtils.notificationIdFor(reminderId, slot),
      );
    }
  }

  @override
  Future<void> cancelMedicationNagChain(int reminderId) async {
    await init();
    final endSlot =
        AppLimits.medicationNagSlotStart + AppLimits.medicationNagCountAndroid;
    for (var slot = AppLimits.medicationNagSlotStart; slot < endSlot; slot++) {
      await _plugin.cancel(
        id: TimeUtils.notificationIdFor(reminderId, slot),
      );
    }
    await _plugin.cancel(
      id: TimeUtils.notificationIdFor(reminderId, AppLimits.snoozeSlot),
    );
  }

  @override
  Future<void> scheduleMedicationNagChain({
    required int reminderId,
    required String title,
    String? body,
    int intervalMinutes = AppLimits.medicationNagIntervalMinutes,
    int? repeatCount,
  }) async {
    await init();
    await cancelMedicationNagChain(reminderId);

    final count = repeatCount ??
        (_isApplePlatform
            ? AppLimits.medicationNagCountIos
            : AppLimits.medicationNagCountAndroid);
    final scheduleMode = await _resolveScheduleMode();
    final now = _nowProvider();
    final details = _detailsForCategory(NotificationChannelConfig.medicationId);
    final payload = _buildPayload(
      reminderId: reminderId,
      categoryId: ReminderCategory.medication.name,
      title: title,
      body: body,
    );
    final trimmedNote = body?.trim();
    final notePrefix =
        (trimmedNote != null && trimmedNote.isNotEmpty) ? '$trimmedNote ' : '';

    for (var i = 0; i < count; i++) {
      final scheduledDate = tz.TZDateTime.from(
        now.add(Duration(minutes: intervalMinutes * (i + 1))),
        tz.local,
      );
      final notificationId = TimeUtils.notificationIdFor(
        reminderId,
        AppLimits.medicationNagSlotStart + i,
      );
      await _zonedScheduleWithFallback(
        id: notificationId,
        title: 'Uống thuốc! Uống thuốc! — $title',
        body:
            '$notePrefix(Nhắc lại lần ${i + 1} · mỗi $intervalMinutes phút)',
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: payload,
      );
    }
  }

  @override
  Future<void> rescheduleAll(List<Reminder> reminders) async {
    await init();
    await _refreshTimezone();
    await _plugin.cancelAllPendingNotifications();

    final scheduleMode = await _resolveScheduleMode();
    final now = tz.TZDateTime.from(_nowProvider(), tz.local);

    final allEntries = <_ScheduledEntry>[];
    for (final reminder in reminders) {
      if (!reminder.enabled || reminder.id == null) continue;
      allEntries.addAll(buildScheduleEntries(reminder, now: now));
    }

    final entriesToSchedule = _isApplePlatform
        ? prioritizeEntriesForApple(allEntries)
        : (List<_ScheduledEntry>.from(allEntries)
          ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate)));

    for (final entry in entriesToSchedule) {
      final reminder = entry.reminder;
      await _zonedScheduleWithFallback(
        id: entry.notificationId,
        title: _titleForEntry(entry),
        body: _bodyForEntry(entry),
        scheduledDate: entry.scheduledDate,
        notificationDetails: _detailsForCategory(reminder.category.name),
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: entry.matchComponents,
        payload: _buildPayload(
          reminderId: reminder.id!,
          categoryId: reminder.category.name,
          title: reminder.title,
          body: reminder.category == ReminderCategory.medication
              ? reminder.note
              : null,
        ),
      );
    }
  }

  @override
  Future<void> scheduleSnooze({
    required int reminderId,
    required String title,
    String? body,
    required String categoryId,
    Duration delay = const Duration(minutes: 10),
  }) async {
    await init();
    final scheduleMode = await _resolveScheduleMode();
    final snoozeTime = tz.TZDateTime.from(_nowProvider().add(delay), tz.local);
    final snoozeId =
        TimeUtils.notificationIdFor(reminderId, AppLimits.snoozeSlot);

    await _zonedScheduleWithFallback(
      id: snoozeId,
      title: 'Nhắc lại: $title',
      body: body ?? 'Đã hoãn 10 phút',
      scheduledDate: snoozeTime,
      notificationDetails: _detailsForCategory(categoryId),
      androidScheduleMode: scheduleMode,
      payload: 'reminder:$reminderId:$categoryId:$title',
    );
  }

  @override
  Future<int> getPendingNotificationsCount() async {
    await init();
    try {
      final pending = await _plugin.pendingNotificationRequests();
      return pending.length;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<void> showInstantTestNotification({
    String? title,
    String? body,
    ReminderCategory? category,
  }) async {
    await init();
    await requestPermissions();
    final cat = category ?? ReminderCategory.meal;
    if (cat == ReminderCategory.medication &&
        defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        await const MethodChannel(voicePreviewChannelName)
            .invokeMethod<bool>('playMedicationVoice');
      } catch (_) {}
    }
    final resolvedTitle = title ?? 'Thử chuông báo Nhắc Nhở';
    final resolvedBody = body ??
        'Thông báo hoạt động bình thường! Bạn có thể bấm "Hoãn 10 phút" ngay bên dưới.';
    await _plugin.show(
      id: 999999,
      title: resolvedTitle,
      body: resolvedBody,
      notificationDetails: _detailsForCategory(cat.name),
      payload: 'reminder:9999:${cat.name}:$resolvedTitle',
    );
  }

  Future<void> _zonedScheduleWithFallback({
    required int id,
    required String title,
    String? body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    DateTimeComponents? matchDateTimeComponents,
    String? payload,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: androidScheduleMode,
        matchDateTimeComponents: matchDateTimeComponents,
        payload: payload,
      );
    } on PlatformException {
      if (androidScheduleMode == AndroidScheduleMode.exactAllowWhileIdle) {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: matchDateTimeComponents,
          payload: payload,
        );
      } else {
        rethrow;
      }
    }
  }

  Future<AndroidScheduleMode> _resolveScheduleMode() async {
    final exactAllowed = await canScheduleExactAlarms();
    return exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  @visibleForTesting
  List<ScheduledNotificationSpec> prioritizeEntriesForApple(
    List<ScheduledNotificationSpec> allEntries, {
    int maxSlots = AppLimits.maxIosScheduledNotifications,
    bool Function(ScheduledNotificationSpec entry)? isMedicationOverride,
  }) {
    final isMedication = isMedicationOverride ??
        (entry) => entry.reminder.category == ReminderCategory.medication;

    final medicationBaseEntries = <ScheduledNotificationSpec>[];
    final medicationNagEntries = <ScheduledNotificationSpec>[];
    final otherEntries = <ScheduledNotificationSpec>[];
    for (final entry in allEntries) {
      if (isMedication(entry)) {
        if (entry.isNagFollowUp) {
          medicationNagEntries.add(entry);
        } else {
          medicationBaseEntries.add(entry);
        }
      } else {
        otherEntries.add(entry);
      }
    }

    medicationBaseEntries
        .sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
    medicationNagEntries
        .sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
    otherEntries.sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));

    return <ScheduledNotificationSpec>[
      ...medicationBaseEntries,
      ...medicationNagEntries,
      ...otherEntries,
    ].take(maxSlots).toList(growable: false);
  }

  @visibleForTesting
  NotificationDetails detailsForCategory(String categoryId) =>
      _detailsForCategory(categoryId);

  NotificationDetails _detailsForCategory(String categoryId) {
    final isMedication = categoryId == NotificationChannelConfig.medicationId ||
        categoryId == ReminderCategory.medication.name;
    final (channelId, channelName, channelDesc) = switch (categoryId) {
      NotificationChannelConfig.medicationId || 'medication' => (
        NotificationChannelConfig.medicationId,
        NotificationChannelConfig.medicationName,
        NotificationChannelConfig.medicationDescription,
      ),
      NotificationChannelConfig.mealId => (
        NotificationChannelConfig.mealId,
        NotificationChannelConfig.mealName,
        NotificationChannelConfig.mealDescription,
      ),
      NotificationChannelConfig.hydrationId => (
        NotificationChannelConfig.hydrationId,
        NotificationChannelConfig.hydrationName,
        NotificationChannelConfig.hydrationDescription,
      ),
      NotificationChannelConfig.sleepId => (
        NotificationChannelConfig.sleepId,
        NotificationChannelConfig.sleepName,
        NotificationChannelConfig.sleepDescription,
      ),
      _ => (
        NotificationChannelConfig.taskId,
        NotificationChannelConfig.taskName,
        NotificationChannelConfig.taskDescription,
      ),
    };

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: isMedication ? Importance.max : Importance.high,
        priority: isMedication ? Priority.max : Priority.high,
        icon: 'ic_notification',
        playSound: true,
        sound: isMedication
            ? const RawResourceAndroidNotificationSound(
                NotificationChannelConfig.medicationSoundRaw,
              )
            : null,
        actions: isMedication
            ? const [
                AndroidNotificationAction(
                  markDoneActionId,
                  'Đã uống xong',
                  showsUserInterface: false,
                  cancelNotification: true,
                ),
                AndroidNotificationAction(
                  snooze5mActionId,
                  'Uống sau (mỗi 5p)',
                  showsUserInterface: false,
                  cancelNotification: true,
                ),
              ]
            : const [
                AndroidNotificationAction(
                  snoozeActionId,
                  'Hoãn 10 phút',
                  showsUserInterface: false,
                  cancelNotification: true,
                ),
              ],
      ),
      iOS: DarwinNotificationDetails(
        categoryIdentifier:
            isMedication ? iosMedicationCategoryId : iosReminderCategoryId,
        sound: isMedication ? NotificationChannelConfig.medicationSoundIos : null,
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.active,
      ),
    );
  }

  @visibleForTesting
  List<ScheduledNotificationSpec> buildScheduleEntries(
    Reminder reminder, {
    required tz.TZDateTime now,
    int? medicationNagCount,
  }) {
    final reminderId = reminder.id;
    if (reminderId == null) return const [];

    final baseEntries = <_ScheduledEntry>[];

    switch (reminder.repeat) {
      case RepeatType.once:
        final dt = TimeUtils.parseDateAtTime(
          reminder.date,
          reminder.hour,
          reminder.minute,
          location: now.location,
        );
        if (dt == null || !dt.isAfter(now)) return const [];
        baseEntries.add(
          _ScheduledEntry(
            reminder: reminder,
            notificationId: TimeUtils.notificationIdFor(reminderId, 0),
            scheduledDate: dt,
            matchComponents: null,
          ),
        );

      case RepeatType.daily:
        baseEntries.add(
          _ScheduledEntry(
            reminder: reminder,
            notificationId: TimeUtils.notificationIdFor(reminderId, 0),
            scheduledDate: TimeUtils.nextInstanceOf(
              reminder.hour,
              reminder.minute,
              now: now,
              location: now.location,
            ),
            matchComponents: DateTimeComponents.time,
          ),
        );

      case RepeatType.weekly:
        for (var bit = 0; bit < 7; bit++) {
          if ((reminder.weekdaysMask & (1 << bit)) == 0) continue;
          final weekday = bit + 1;
          baseEntries.add(
            _ScheduledEntry(
              reminder: reminder,
              notificationId: TimeUtils.notificationIdFor(reminderId, weekday),
              scheduledDate: TimeUtils.nextInstanceOfWeekday(
                weekday,
                reminder.hour,
                reminder.minute,
                now: now,
                location: now.location,
              ),
              matchComponents: DateTimeComponents.dayOfWeekAndTime,
            ),
          );
        }

      case RepeatType.interval:
        final intervalMin = reminder.intervalMinutes;
        final endHour = reminder.endHour;
        final endMinute = reminder.endMinute;
        if (intervalMin == null || endHour == null || endMinute == null) {
          return const [];
        }
        final slots = TimeUtils.generateIntervalSlots(
          startHour: reminder.hour,
          startMinute: reminder.minute,
          endHour: endHour,
          endMinute: endMinute,
          intervalMinutes: intervalMin,
        );
        for (var i = 0; i < slots.length; i++) {
          final slot = slots[i];
          baseEntries.add(
            _ScheduledEntry(
              reminder: reminder,
              notificationId: TimeUtils.notificationIdFor(
                reminderId,
                AppLimits.intervalSlotStart + i,
              ),
              scheduledDate: TimeUtils.nextInstanceOf(
                slot.hour,
                slot.minute,
                now: now,
                location: now.location,
              ),
              matchComponents: DateTimeComponents.time,
            ),
          );
        }
    }

    if (reminder.category != ReminderCategory.medication ||
        baseEntries.isEmpty) {
      return baseEntries;
    }

    final earliestBaseDate = baseEntries
        .map((e) => e.scheduledDate)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final nagCount = medicationNagCount ??
        (_isApplePlatform
            ? AppLimits.medicationNagCountIos
            : AppLimits.medicationNagCountAndroid);

    for (var i = 0; i < nagCount; i++) {
      baseEntries.add(
        _ScheduledEntry(
          reminder: reminder,
          notificationId: TimeUtils.notificationIdFor(
            reminderId,
            AppLimits.medicationNagSlotStart + i,
          ),
          scheduledDate: earliestBaseDate.add(
            Duration(minutes: AppLimits.medicationNagIntervalMinutes * (i + 1)),
          ),
          matchComponents: null,
          isNagFollowUp: true,
          nagIndex: i + 1,
        ),
      );
    }

    return baseEntries;
  }
}

class ScheduledNotificationSpec {
  const ScheduledNotificationSpec({
    required this.reminder,
    required this.notificationId,
    required this.scheduledDate,
    required this.matchComponents,
    this.isNagFollowUp = false,
    this.nagIndex,
  });

  final Reminder reminder;
  final int notificationId;
  final tz.TZDateTime scheduledDate;
  final DateTimeComponents? matchComponents;
  final bool isNagFollowUp;
  final int? nagIndex;
}

typedef _ScheduledEntry = ScheduledNotificationSpec;
