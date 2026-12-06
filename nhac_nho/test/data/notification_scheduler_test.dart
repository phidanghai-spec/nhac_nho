// Unit test cho NotificationSchedulerImpl bằng mocktail.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nhac_nho/core/constants.dart';
import 'package:nhac_nho/data/notification_scheduler_impl.dart';
import 'package:nhac_nho/domain/entities/completion_log.dart';
import 'package:nhac_nho/domain/entities/reminder.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class MockFlutterLocalNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

class MockAndroidPlugin extends Mock
    implements AndroidFlutterLocalNotificationsPlugin {}

class MockIOSPlugin extends Mock
    implements IOSFlutterLocalNotificationsPlugin {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    tz_data.initializeTimeZones();
    registerFallbackValue(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
    registerFallbackValue(
      tz.TZDateTime(tz.getLocation('Asia/Ho_Chi_Minh'), 2026, 11, 17, 8, 0),
    );
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(AndroidScheduleMode.inexactAllowWhileIdle);
    registerFallbackValue(
      const AndroidNotificationChannel('id', 'name'),
    );
  });

  late MockFlutterLocalNotificationsPlugin mockPlugin;
  late MockAndroidPlugin mockAndroidPlugin;
  late MockIOSPlugin mockIOSPlugin;
  late NotificationSchedulerImpl scheduler;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    mockPlugin = MockFlutterLocalNotificationsPlugin();
    mockAndroidPlugin = MockAndroidPlugin();
    mockIOSPlugin = MockIOSPlugin();

    when(
      () => mockPlugin.initialize(
        settings: any(named: 'settings'),
        onDidReceiveNotificationResponse: any(
          named: 'onDidReceiveNotificationResponse',
        ),
        onDidReceiveBackgroundNotificationResponse: any(
          named: 'onDidReceiveBackgroundNotificationResponse',
        ),
      ),
    ).thenAnswer((_) async => true);

    when(
      () => mockPlugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>(),
    ).thenReturn(mockAndroidPlugin);
    when(
      () => mockPlugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>(),
    ).thenReturn(mockIOSPlugin);

    when(() => mockAndroidPlugin.createNotificationChannel(any()))
        .thenAnswer((_) async {});
    when(() => mockAndroidPlugin.canScheduleExactNotifications())
        .thenAnswer((_) async => true);
    when(() => mockAndroidPlugin.requestNotificationsPermission())
        .thenAnswer((_) async => true);
    when(
      () => mockIOSPlugin.requestPermissions(
        alert: any(named: 'alert'),
        badge: any(named: 'badge'),
        sound: any(named: 'sound'),
      ),
    ).thenAnswer((_) async => true);

    when(() => mockPlugin.cancel(id: any(named: 'id')))
        .thenAnswer((_) async {});
    when(() => mockPlugin.cancelAllPendingNotifications())
        .thenAnswer((_) async {});
    when(() => mockPlugin.pendingNotificationRequests())
        .thenAnswer((_) async => []);
    when(
      () => mockPlugin.show(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        notificationDetails: any(named: 'notificationDetails'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockPlugin.zonedSchedule(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: any(named: 'androidScheduleMode'),
        matchDateTimeComponents: any(named: 'matchDateTimeComponents'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});

    scheduler = NotificationSchedulerImpl(
      plugin: mockPlugin,
      timezoneLookup: () async => 'Asia/Ho_Chi_Minh',
      nowProvider: () => DateTime(2026, 11, 17, 7, 0),
    );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  test('init tạo đủ 5 notification channels (bao gồm medication) và đăng ký iOS category', () async {
    await scheduler.init();
    verify(() => mockAndroidPlugin.createNotificationChannel(any())).called(5);

    final captured = verify(
      () => mockPlugin.initialize(
        settings: captureAny(named: 'settings'),
        onDidReceiveNotificationResponse: any(
          named: 'onDidReceiveNotificationResponse',
        ),
        onDidReceiveBackgroundNotificationResponse: any(
          named: 'onDidReceiveBackgroundNotificationResponse',
        ),
      ),
    ).captured;

    final initSettings = captured.single as InitializationSettings;
    final categories = initSettings.iOS?.notificationCategories ?? const [];
    expect(categories, hasLength(2));
    expect(
      categories[0].identifier,
      NotificationSchedulerImpl.iosReminderCategoryId,
    );
    expect(
      categories[0].actions.map((a) => a.identifier).toList(),
      [
        NotificationSchedulerImpl.markDoneActionId,
        NotificationSchedulerImpl.snoozeActionId,
      ],
    );
    expect(
      categories[1].identifier,
      NotificationSchedulerImpl.iosMedicationCategoryId,
    );
    expect(
      categories[1].actions.map((a) => a.identifier).toList(),
      [
        NotificationSchedulerImpl.markDoneActionId,
        NotificationSchedulerImpl.snooze5mActionId,
      ],
    );
  });

  test('scheduleReminder kiểu daily dùng slot 0 và matchDateTimeComponents.time', () async {
    const reminder = Reminder(
      id: 3,
      title: 'Bữa sáng',
      note: 'Trứng và yến mạch',
      category: ReminderCategory.meal,
      isRoutine: true,
      hour: 7,
      minute: 30,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T00:00:00Z',
    );

    await scheduler.scheduleReminder(reminder);

    verify(() => mockPlugin.cancel(id: any(named: 'id'))).called(100);
    verify(
      () => mockPlugin.zonedSchedule(
        id: 300,
        title: 'Bữa sáng',
        body: 'Trứng và yến mạch',
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'reminder:3:meal:Bữa sáng',
      ),
    ).called(1);
  });

  test('scheduleReminder kiểu weekly lên lịch vào slot 1..7 và dayOfWeekAndTime', () async {
    // Thứ 2 (bit 0 -> slot 1) và Thứ 5 (bit 3 -> slot 4)
    const reminder = Reminder(
      id: 4,
      title: 'Họp tuần',
      category: ReminderCategory.task,
      isRoutine: false,
      hour: 9,
      minute: 0,
      repeat: RepeatType.weekly,
      weekdaysMask: (1 << 0) | (1 << 3),
      createdAt: '2026-11-17T00:00:00Z',
    );

    await scheduler.scheduleReminder(reminder);

    verify(
      () => mockPlugin.zonedSchedule(
        id: 401,
        title: 'Họp tuần',
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: any(named: 'payload'),
      ),
    ).called(1);

    verify(
      () => mockPlugin.zonedSchedule(
        id: 404,
        title: 'Họp tuần',
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: any(named: 'payload'),
      ),
    ).called(1);
  });

  test('scheduleReminder kiểu interval đặt vào slot 10..29 và rơi về inexact khi không có quyền exact', () async {
    when(() => mockAndroidPlugin.canScheduleExactNotifications())
        .thenAnswer((_) async => false);

    const reminder = Reminder(
      id: 7,
      title: 'Uống nước',
      category: ReminderCategory.hydration,
      isRoutine: true,
      hour: 8,
      minute: 0,
      repeat: RepeatType.interval,
      intervalMinutes: 120,
      endHour: 12,
      endMinute: 0,
      createdAt: '2026-11-17T00:00:00Z',
    );

    await scheduler.scheduleReminder(reminder);

    // 08:00, 10:00, 12:00 => slot 10, 11, 12 => IDs 710, 711, 712
    for (final expectedId in [710, 711, 712]) {
      verify(
        () => mockPlugin.zonedSchedule(
          id: expectedId,
          title: 'Uống nước',
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: any(named: 'payload'),
        ),
      ).called(1);
    }
  });

  test('scheduleSnooze đặt lịch hoãn 10 phút vào slot 99 (reminderId * 100 + 99)', () async {
    await scheduler.scheduleSnooze(
      reminderId: 9,
      title: 'Uống nước',
      categoryId: 'hydration',
    );

    verify(
      () => mockPlugin.zonedSchedule(
        id: 999,
        title: 'Nhắc lại: Uống nước',
        body: 'Đã hoãn 10 phút',
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: null,
        payload: 'reminder:9:hydration:Uống nước',
      ),
    ).called(1);
  });

  test('scheduleReminder kiểu once chỉ đặt lịch khi mốc giờ ở tương lai', () async {
    const pastOnce = Reminder(
      id: 11,
      title: 'Nhắc cũ',
      category: ReminderCategory.task,
      isRoutine: false,
      hour: 6,
      minute: 0,
      repeat: RepeatType.once,
      date: '2026-11-17', // nowProvider = 07:00 => đã qua
      createdAt: '2026-11-17T00:00:00Z',
    );
    await scheduler.scheduleReminder(pastOnce);
    verifyNever(
      () => mockPlugin.zonedSchedule(
        id: 1100,
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: any(named: 'androidScheduleMode'),
        matchDateTimeComponents: any(named: 'matchDateTimeComponents'),
        payload: any(named: 'payload'),
      ),
    );

    const futureOnce = Reminder(
      id: 12,
      title: 'Họp chiều',
      category: ReminderCategory.task,
      isRoutine: false,
      hour: 15,
      minute: 0,
      repeat: RepeatType.once,
      date: '2026-11-17',
      createdAt: '2026-11-17T00:00:00Z',
    );
    await scheduler.scheduleReminder(futureOnce);
    verify(
      () => mockPlugin.zonedSchedule(
        id: 1200,
        title: 'Họp chiều',
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: null,
        payload: 'reminder:12:task:Họp chiều',
      ),
    ).called(1);
  });

  test('rescheduleAll bỏ qua nhắc đang tắt (enabled = false)', () async {
    const enabledR = Reminder(
      id: 1,
      title: 'Bật',
      category: ReminderCategory.meal,
      isRoutine: true,
      hour: 12,
      minute: 0,
      repeat: RepeatType.daily,
      enabled: true,
      createdAt: '2026-11-17T00:00:00Z',
    );
    const disabledR = Reminder(
      id: 2,
      title: 'Tắt',
      category: ReminderCategory.meal,
      isRoutine: true,
      hour: 18,
      minute: 0,
      repeat: RepeatType.daily,
      enabled: false,
      createdAt: '2026-11-17T00:00:00Z',
    );

    await scheduler.rescheduleAll([enabledR, disabledR]);

    verify(() => mockPlugin.cancelAllPendingNotifications()).called(1);
    verify(
      () => mockPlugin.zonedSchedule(
        id: 100,
        title: 'Bật',
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: any(named: 'payload'),
      ),
    ).called(1);
    verifyNever(
      () => mockPlugin.zonedSchedule(
        id: 200,
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: any(named: 'androidScheduleMode'),
        matchDateTimeComponents: any(named: 'matchDateTimeComponents'),
        payload: any(named: 'payload'),
      ),
    );
  });

  test('getPendingNotificationsCount trả về đúng số lượng thông báo đang chờ', () async {
    when(() => mockPlugin.pendingNotificationRequests()).thenAnswer(
      (_) async => const [
        PendingNotificationRequest(100, 'A', 'B', null),
        PendingNotificationRequest(200, 'C', 'D', null),
      ],
    );
    final count = await scheduler.getPendingNotificationsCount();
    expect(count, 2);
  });

  test('showInstantTestNotification gọi requestPermissions và plugin.show với kênh và payload hợp lệ', () async {
    await scheduler.showInstantTestNotification(
      title: 'Kiểm tra chuông',
      body: 'Nội dung thử',
      category: ReminderCategory.hydration,
    );

    verify(() => mockAndroidPlugin.requestNotificationsPermission()).called(1);
    verify(
      () => mockPlugin.show(
        id: 999999,
        title: 'Kiểm tra chuông',
        body: 'Nội dung thử',
        notificationDetails: any(named: 'notificationDetails'),
        payload: 'reminder:9999:hydration:Kiểm tra chuông',
      ),
    ).called(1);
  });

  test('showInstantTestNotification với medication trên iOS xin quyền, phát voice_preview qua AVAudioPlayer và hiển thị banner', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    const channel =
        MethodChannel(NotificationSchedulerImpl.voicePreviewChannelName);
    final invokedMethods = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      invokedMethods.add(call.method);
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    await scheduler.showInstantTestNotification(
      title: 'Uống thuốc! Uống thuốc! — Vitamin C',
      body: '1 viên sau ăn sáng',
      category: ReminderCategory.medication,
    );

    verify(
      () => mockIOSPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      ),
    ).called(1);
    expect(invokedMethods, ['playMedicationVoice']);
    verify(
      () => mockPlugin.show(
        id: 999999,
        title: 'Uống thuốc! Uống thuốc! — Vitamin C',
        body: '1 viên sau ăn sáng',
        notificationDetails: any(named: 'notificationDetails'),
        payload: 'reminder:9999:medication:Uống thuốc! Uống thuốc! — Vitamin C',
      ),
    ).called(1);
  });

  test('detailsForCategory thiết lập active interruptionLevel, banner/list & custom voice cho medication trên iOS', () {
    final medDetails =
        scheduler.detailsForCategory(NotificationChannelConfig.medicationId);
    expect(medDetails.android?.channelId, NotificationChannelConfig.medicationId);
    expect(medDetails.android?.importance, Importance.max);
    expect(medDetails.android?.playSound, isTrue);
    expect(
      medDetails.android?.sound,
      isA<RawResourceAndroidNotificationSound>().having(
        (s) => s.sound,
        'sound',
        NotificationChannelConfig.medicationSoundRaw,
      ),
    );
    expect(
      medDetails.android?.actions?.map((a) => a.id).toList(),
      [
        NotificationSchedulerImpl.markDoneActionId,
        NotificationSchedulerImpl.snooze5mActionId,
      ],
    );
    expect(
      medDetails.iOS?.categoryIdentifier,
      NotificationSchedulerImpl.iosMedicationCategoryId,
    );
    expect(medDetails.iOS?.sound, 'uong_thuoc_voice.wav');
    expect(medDetails.iOS?.presentAlert, isTrue);
    expect(medDetails.iOS?.presentBanner, isTrue);
    expect(medDetails.iOS?.presentList, isTrue);
    expect(medDetails.iOS?.presentBadge, isTrue);
    expect(medDetails.iOS?.presentSound, isTrue);
    expect(medDetails.iOS?.interruptionLevel, InterruptionLevel.active);

    // Chấp nhận cả enum name 'medication'
    final medByEnumName =
        scheduler.detailsForCategory(ReminderCategory.medication.name);
    expect(medByEnumName.android?.channelId, NotificationChannelConfig.medicationId);
    expect(medByEnumName.iOS?.sound, 'uong_thuoc_voice.wav');
    expect(medByEnumName.iOS?.presentBanner, isTrue);
    expect(medByEnumName.iOS?.presentList, isTrue);
    expect(medByEnumName.iOS?.presentSound, isTrue);
    expect(medByEnumName.iOS?.interruptionLevel, InterruptionLevel.active);

    final waterDetails =
        scheduler.detailsForCategory(NotificationChannelConfig.hydrationId);
    expect(
      waterDetails.iOS?.categoryIdentifier,
      NotificationSchedulerImpl.iosReminderCategoryId,
    );
    expect(waterDetails.iOS?.sound, isNull);
    expect(waterDetails.iOS?.presentBanner, isTrue);
    expect(waterDetails.iOS?.presentList, isTrue);
    expect(waterDetails.iOS?.presentSound, isTrue);
    expect(waterDetails.iOS?.interruptionLevel, InterruptionLevel.active);
  });

  test('prioritizeEntriesForApple giữ lịch uống thuốc trước các slot interval vượt quá giới hạn 60 trên iOS', () {
    final location = tz.getLocation('Asia/Ho_Chi_Minh');
    final baseTime = tz.TZDateTime(location, 2026, 11, 17, 7, 0);

    // 65 slot uống nước định kỳ diễn ra sớm trong ngày (07:05 .. 17:45)
    final entries = <ScheduledNotificationSpec>[
      for (var i = 0; i < 65; i++)
        ScheduledNotificationSpec(
          reminder: Reminder(
            id: 100 + i,
            title: 'Uống nước #$i',
            category: ReminderCategory.hydration,
            isRoutine: true,
            hour: 7,
            minute: 0,
            repeat: RepeatType.interval,
            createdAt: '2026-11-17T00:00:00Z',
          ),
          notificationId: (100 + i) * 100,
          scheduledDate: baseTime.add(Duration(minutes: 5 + i * 10)),
          matchComponents: DateTimeComponents.time,
        ),
    ];

    // 2 lịch uống thuốc tối muộn (21:00 và 22:00) — muộn hơn tất cả 65 slot nước
    final med1 = ScheduledNotificationSpec(
      reminder: const Reminder(
        id: 901,
        title: 'Thuốc huyết áp tối',
        category: ReminderCategory.task,
        isRoutine: true,
        hour: 21,
        minute: 0,
        repeat: RepeatType.daily,
        createdAt: '2026-11-17T00:00:00Z',
      ),
      notificationId: 90100,
      scheduledDate: tz.TZDateTime(location, 2026, 11, 17, 21, 0),
      matchComponents: DateTimeComponents.time,
    );
    final med2 = ScheduledNotificationSpec(
      reminder: const Reminder(
        id: 902,
        title: 'Vitamin D3',
        category: ReminderCategory.task,
        isRoutine: true,
        hour: 22,
        minute: 0,
        repeat: RepeatType.daily,
        createdAt: '2026-11-17T00:00:00Z',
      ),
      notificationId: 90200,
      scheduledDate: tz.TZDateTime(location, 2026, 11, 17, 22, 0),
      matchComponents: DateTimeComponents.time,
    );
    entries.addAll([med2, med1]);

    final prioritized = scheduler.prioritizeEntriesForApple(
      entries,
      isMedicationOverride: (entry) =>
          entry.reminder.id == 901 || entry.reminder.id == 902,
    );

    expect(prioritized, hasLength(AppLimits.maxIosScheduledNotifications));
    expect(prioritized[0].notificationId, 90100);
    expect(prioritized[1].notificationId, 90200);
    // 58 slot uống nước sớm nhất vẫn được giữ lại theo thứ tự thời gian
    expect(prioritized[2].notificationId, 10000);
    expect(prioritized.last.notificationId, (100 + 57) * 100);
  });

  test('rescheduleAll trên iOS giới hạn tối đa 60 thông báo trong sliding window', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    // 4 nhắc interval × 20 slot mỗi nhắc = 80 thông báo tổng cộng
    final reminders = [
      for (var i = 1; i <= 4; i++)
        Reminder(
          id: i,
          title: 'Uống nước $i',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 8,
          minute: 0,
          repeat: RepeatType.interval,
          intervalMinutes: 30,
          endHour: 22,
          endMinute: 0,
          createdAt: '2026-11-17T00:00:00Z',
        ),
    ];

    await scheduler.rescheduleAll(reminders);

    verify(
      () => mockPlugin.zonedSchedule(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: any(named: 'androidScheduleMode'),
        matchDateTimeComponents: any(named: 'matchDateTimeComponents'),
        payload: any(named: 'payload'),
      ),
    ).called(AppLimits.maxIosScheduledNotifications);
  });

  test('State 3 (Missed): buildScheduleEntries tự gắn chuỗi nhắc mỗi 5 phút cho thuốc', () {
    final location = tz.getLocation('Asia/Ho_Chi_Minh');
    final now = tz.TZDateTime(location, 2026, 11, 17, 7, 0);
    const medReminder = Reminder(
      id: 5,
      title: 'Paracetamol 500mg',
      note: 'Uống sau ăn no',
      category: ReminderCategory.medication,
      isRoutine: true,
      hour: 8,
      minute: 0,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T00:00:00Z',
    );

    final androidEntries = scheduler.buildScheduleEntries(medReminder, now: now);
    expect(androidEntries, hasLength(1 + AppLimits.medicationNagCountAndroid));
    expect(androidEntries.first.isNagFollowUp, isFalse);
    expect(androidEntries.first.notificationId, 500);

    for (var i = 0; i < AppLimits.medicationNagCountAndroid; i++) {
      final nag = androidEntries[i + 1];
      expect(nag.isNagFollowUp, isTrue);
      expect(nag.nagIndex, i + 1);
      expect(nag.notificationId, 500 + AppLimits.medicationNagSlotStart + i);
      expect(
        nag.scheduledDate,
        androidEntries.first.scheduledDate.add(
          Duration(minutes: AppLimits.medicationNagIntervalMinutes * (i + 1)),
        ),
      );
    }

    // Trên iOS giới hạn 6 lần nhắc tiếp
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final iosEntries = scheduler.buildScheduleEntries(medReminder, now: now);
    expect(iosEntries, hasLength(1 + AppLimits.medicationNagCountIos));
  });

  test('State 2 (Snooze 5p): scheduleMedicationNagChain hủy chuỗi cũ và đặt lịch mỗi 5 phút kèm giọng nói', () async {
    await scheduler.scheduleMedicationNagChain(
      reminderId: 8,
      title: 'Thuốc huyết áp',
      body: '1 viên sau ăn sáng',
      repeatCount: 3,
    );

    // 12 nag slots (30..41) + 1 snooze slot (99) = 13 lần cancel
    verify(() => mockPlugin.cancel(id: any(named: 'id'))).called(13);

    for (var i = 0; i < 3; i++) {
      final captured = verify(
        () => mockPlugin.zonedSchedule(
          id: 800 + AppLimits.medicationNagSlotStart + i,
          title: 'Uống thuốc! Uống thuốc! — Thuốc huyết áp',
          body: '1 viên sau ăn sáng (Nhắc lại lần ${i + 1} · mỗi 5 phút)',
          scheduledDate: captureAny(named: 'scheduledDate'),
          notificationDetails: captureAny(named: 'notificationDetails'),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: null,
          payload: any(named: 'payload'),
        ),
      ).captured;

      final scheduledDate = captured[0] as tz.TZDateTime;
      final details = captured[1] as NotificationDetails;
      expect(
        scheduledDate.difference(
          tz.TZDateTime.from(
            DateTime(2026, 11, 17, 7, 0),
            tz.getLocation('Asia/Ho_Chi_Minh'),
          ),
        ),
        Duration(minutes: 5 * (i + 1)),
      );
      expect(details.android?.channelId, NotificationChannelConfig.medicationId);
      expect(details.iOS?.sound, NotificationChannelConfig.medicationSoundIos);
    }
  });

  test('State 1 (Done từ màn hình khóa): handleNotificationResponse với mark_done hủy nag chain và lưu CompletionLog', () async {
    final persisted = <CompletionLog>[];
    final testScheduler = NotificationSchedulerImpl(
      plugin: mockPlugin,
      timezoneLookup: () async => 'Asia/Ho_Chi_Minh',
      nowProvider: () => DateTime(2026, 11, 17, 8, 5),
      completionPersister: (log) async => persisted.add(log),
    );

    await testScheduler.handleNotificationResponse(
      const NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: NotificationSchedulerImpl.markDoneActionId,
        payload: 'reminder:15:medication:Vitamin D3\u001FUống sau bữa sáng',
      ),
    );

    verify(() => mockPlugin.cancel(id: 1530)).called(1);
    verify(() => mockPlugin.cancel(id: 1541)).called(1);
    verify(() => mockPlugin.cancel(id: 1599)).called(1);
    expect(persisted, hasLength(1));
    expect(persisted.first.reminderId, 15);
    expect(persisted.first.date, '2026-11-17');
    expect(persisted.first.status, CompletionStatus.done);
  });

  test('handleNotificationResponse với snooze_5m kích hoạt lại chuỗi nhắc mỗi 5 phút', () async {
    await scheduler.handleNotificationResponse(
      const NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: NotificationSchedulerImpl.snooze5mActionId,
        payload: 'reminder:21:medication:Amlodipin\u001F1 viên sáng',
      ),
    );

    verify(
      () => mockPlugin.zonedSchedule(
        id: 2130,
        title: 'Uống thuốc! Uống thuốc! — Amlodipin',
        body: '1 viên sáng (Nhắc lại lần 1 · mỗi 5 phút)',
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: null,
        payload: any(named: 'payload'),
      ),
    ).called(1);
  });

  test('prioritizeEntriesForApple xếp thuốc gốc trước thuốc nag và các nhóm khác', () {
    final location = tz.getLocation('Asia/Ho_Chi_Minh');
    const med = Reminder(
      id: 901,
      title: 'Thuốc sáng',
      category: ReminderCategory.medication,
      isRoutine: true,
      hour: 8,
      minute: 0,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T00:00:00Z',
    );
    const other = Reminder(
      id: 100,
      title: 'Uống nước',
      category: ReminderCategory.hydration,
      isRoutine: true,
      hour: 7,
      minute: 30,
      repeat: RepeatType.daily,
      createdAt: '2026-11-17T00:00:00Z',
    );

    final baseMed = ScheduledNotificationSpec(
      reminder: med,
      notificationId: 90100,
      scheduledDate: tz.TZDateTime(location, 2026, 11, 17, 8, 0),
      matchComponents: DateTimeComponents.time,
    );
    final nagMed = ScheduledNotificationSpec(
      reminder: med,
      notificationId: 90130,
      scheduledDate: tz.TZDateTime(location, 2026, 11, 17, 8, 5),
      matchComponents: null,
      isNagFollowUp: true,
      nagIndex: 1,
    );
    final water = ScheduledNotificationSpec(
      reminder: other,
      notificationId: 10000,
      scheduledDate: tz.TZDateTime(location, 2026, 11, 17, 7, 30),
      matchComponents: DateTimeComponents.time,
    );

    final result = scheduler.prioritizeEntriesForApple([water, nagMed, baseMed]);
    expect(result.map((e) => e.notificationId).toList(), [90100, 90130, 10000]);
  });
}
