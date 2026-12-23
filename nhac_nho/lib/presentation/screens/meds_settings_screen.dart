// Màn hình Cài đặt gọn nhẹ cho phiên bản Nhắc Thuốc (chữ lớn, giờ ăn neo thuốc, iOS-safe, miễn trừ y tế).

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../application/providers.dart';
import '../../core/constants.dart';
import '../../core/time_utils.dart';
import '../../domain/entities/body_profile.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/logic/sleep_planner.dart';
import '../theme/app_theme.dart';

class MedsSettingsScreen extends ConsumerStatefulWidget {
  const MedsSettingsScreen({super.key});

  @override
  ConsumerState<MedsSettingsScreen> createState() => _MedsSettingsScreenState();
}

class _MedsSettingsScreenState extends ConsumerState<MedsSettingsScreen>
    with WidgetsBindingObserver {
  bool _notifGranted = false;
  bool _exactAlarmGranted = false;
  bool _batteryIgnored = false;
  bool _loadingPerms = true;

  bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _refreshPermissions() async {
    bool notif = false;
    bool exact = true;
    bool battery = true;
    try {
      notif = (await Permission.notification.status).isGranted;
    } catch (_) {}

    if (!_isIos) {
      exact = false;
      battery = false;
      try {
        exact = await ref
            .read(notificationSchedulerProvider)
            .canScheduleExactAlarms();
      } catch (_) {}
      try {
        battery =
            (await Permission.ignoreBatteryOptimizations.status).isGranted;
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _notifGranted = notif;
        _exactAlarmGranted = exact;
        _batteryIgnored = battery;
        _loadingPerms = false;
      });
    }
  }

  Future<void> _requestNotificationPerm() async {
    try {
      await ref.read(notificationSchedulerProvider).requestPermissions();
    } catch (_) {}
    await _refreshPermissions();
  }

  Future<void> _requestBatteryIgnore() async {
    if (_isIos) return;
    try {
      await Permission.ignoreBatteryOptimizations.request();
    } catch (_) {}
    await _refreshPermissions();
  }

  Future<void> _openSystemSettings() async {
    try {
      await openAppSettings();
    } catch (_) {}
  }

  Future<void> _editTime(
    String currentHhmm,
    Future<void> Function(String newHhmm) onSave,
  ) async {
    final t = ClockTime.parse(currentHhmm);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: t.hour, minute: t.minute),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null) return;
    final formatted = TimeUtils.format24h(picked.hour, picked.minute);
    await onSave(formatted);
  }

  Future<void> _editBedtime(UserSettings settings, ClockTime currentBedtime) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: currentBedtime.hour,
        minute: currentBedtime.minute,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null) return;

    final wake = ClockTime.parse(settings.wakeTime);
    final wakeTotalMin = wake.hour * 60 + wake.minute;
    final bedTotalMin = picked.hour * 60 + picked.minute;
    var diffMin = wakeTotalMin - bedTotalMin;
    if (diffMin <= 0) diffMin += 24 * 60;
    final sleepMin = (diffMin - settings.fallAsleepBufferMin).clamp(240, 720);
    final newSleepHours = (sleepMin / 60.0);

    await ref
        .read(userSettingsProvider.notifier)
        .save(settings.copyWith(sleepHours: newSleepHours));
  }

  Future<void> _clearAllLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(LucideIcons.triangleAlert, size: 32),
        title: const Text('Xóa toàn bộ dữ liệu trên máy?'),
        content: const Text(
          'Hành động này sẽ xóa toàn bộ tủ thuốc, lịch uống thuốc, nhật ký đã uống và khôi phục cài đặt mặc định. Dữ liệu chỉ lưu trên máy nên không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xóa dữ liệu'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final reminderRepo = ref.read(reminderRepositoryProvider);
    final medRepo = ref.read(medicationRepositoryProvider);
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final scheduler = ref.read(notificationSchedulerProvider);

    await reminderRepo.replaceAllReminders(const []);
    final meds = await medRepo.getAll();
    for (final m in meds) {
      if (m.id != null) {
        await medRepo.delete(m.id!);
      }
    }
    try {
      await scheduler.rescheduleAll(const []);
    } catch (_) {}

    await settingsRepo.saveUserSettings(
      const UserSettings(personaMode: ExperiencePersona.seniorEasy),
    );
    await settingsRepo.saveBodyProfile(const BodyProfile());
    await settingsRepo.setOnboardingCompleted(false);

    ref.invalidate(userSettingsProvider);
    ref.invalidate(bodyProfileProvider);
    ref.invalidate(medicationListProvider);
    ref.invalidate(reminderControllerProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa toàn bộ dữ liệu thuốc và lịch trên thiết bị.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(userSettingsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cài đặt'),
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Lỗi cài đặt: $e')),
        data: (settings) {
          final palette =
              BentoPalette.of(context, persona: settings.personaMode);
          final sleepPlan = SleepPlanner.calculate(
            wakeTime: ClockTime.parse(settings.wakeTime),
            sleepHours: settings.sleepHours,
            fallAsleepBufferMin: settings.fallAsleepBufferMin,
            dinnerCutoffHours: settings.dinnerCutoffHours,
            caffeineCutoffHours: settings.caffeineCutoffHours,
            windDownMin: settings.windDownMin,
          );
          final isSenior = settings.personaMode == ExperiencePersona.seniorEasy;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                children: [
                  Text(
                    'Giờ ăn để neo lịch thuốc',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          minTileHeight: 56,
                          leading: Icon(
                            LucideIcons.sunrise,
                            color: palette.accentButter,
                          ),
                          title: const Text('Bữa sáng'),
                          trailing: Text(
                            settings.breakfastTime,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onTap: () => _editTime(
                            settings.breakfastTime,
                            (v) => ref
                                .read(userSettingsProvider.notifier)
                                .save(settings.copyWith(breakfastTime: v)),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          minTileHeight: 56,
                          leading: Icon(
                            LucideIcons.sun,
                            color: palette.accentButter,
                          ),
                          title: const Text('Bữa trưa'),
                          trailing: Text(
                            settings.lunchTime,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onTap: () => _editTime(
                            settings.lunchTime,
                            (v) => ref
                                .read(userSettingsProvider.notifier)
                                .save(settings.copyWith(lunchTime: v)),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          minTileHeight: 56,
                          leading: Icon(
                            LucideIcons.utensils,
                            color: palette.accentButter,
                          ),
                          title: const Text('Bữa tối'),
                          trailing: Text(
                            settings.dinnerTime,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onTap: () => _editTime(
                            settings.dinnerTime,
                            (v) => ref
                                .read(userSettingsProvider.notifier)
                                .save(settings.copyWith(dinnerTime: v)),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          minTileHeight: 56,
                          leading: Icon(
                            LucideIcons.alarmClock,
                            color: palette.accentBlue,
                          ),
                          title: const Text('Thức dậy'),
                          trailing: Text(
                            settings.wakeTime,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onTap: () => _editTime(
                            settings.wakeTime,
                            (v) => ref
                                .read(userSettingsProvider.notifier)
                                .save(settings.copyWith(wakeTime: v)),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          minTileHeight: 56,
                          leading: Icon(
                            LucideIcons.moon,
                            color: palette.accentIndigo,
                          ),
                          title: const Text('Ngủ'),
                          trailing: Text(
                            sleepPlan.bedtime.format24h(),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onTap: () => _editBedtime(settings, sleepPlan.bedtime),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Giao diện',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Sáng'),
                                selected: themeMode == ThemeMode.light,
                                onSelected: (_) => ref
                                    .read(themeModeProvider.notifier)
                                    .setThemeMode(ThemeMode.light),
                              ),
                              ChoiceChip(
                                label: const Text('Tối'),
                                selected: themeMode == ThemeMode.dark,
                                onSelected: (_) => ref
                                    .read(themeModeProvider.notifier)
                                    .setThemeMode(ThemeMode.dark),
                              ),
                              ChoiceChip(
                                label: const Text('Theo hệ thống'),
                                selected: themeMode == ThemeMode.system,
                                onSelected: (_) => ref
                                    .read(themeModeProvider.notifier)
                                    .setThemeMode(ThemeMode.system),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Chữ lớn dễ nhìn'),
                            subtitle: const Text(
                              'Tăng cỡ chữ, độ tương phản cao và nút bấm lớn cho người lớn tuổi.',
                            ),
                            value: isSenior,
                            onChanged: (enabled) {
                              ref.read(userSettingsProvider.notifier).save(
                                    settings.copyWith(
                                      personaMode: enabled
                                          ? ExperiencePersona.seniorEasy
                                          : ExperiencePersona.standard,
                                    ),
                                  );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Thông báo & Giọng nói',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_loadingPerms)
                            const LinearProgressIndicator()
                          else ...[
                            _PermRow(
                              title: 'Quyền thông báo',
                              granted: _notifGranted,
                              detail: _notifGranted
                                  ? 'Đang bật — ứng dụng có thể nhắc uống thuốc đúng giờ.'
                                  : 'Chưa bật — bấm "Xin quyền" hoặc mở Cài đặt hệ thống.',
                              onAction: _requestNotificationPerm,
                              actionLabel: 'Xin quyền',
                            ),
                            if (_isIos) ...[
                              const Divider(height: 20),
                              const Text(
                                '• Bật Thông báo trên Màn hình khóa, Trung tâm thông báo và Biểu ngữ.\n'
                                '• Bật Thông báo nhạy cảm thời gian (Time Sensitive) trong Cài đặt → Thông báo → Nhắc Thuốc để không bị lỡ cữ thuốc.',
                              ),
                            ] else ...[
                              const Divider(height: 20),
                              _PermRow(
                                title: 'Báo thức chính xác',
                                granted: _exactAlarmGranted,
                                detail: _exactAlarmGranted
                                    ? 'Đã cấp — chuông nhắc reo đúng giờ.'
                                    : 'Chưa cấp — nên bật để không trễ cữ thuốc.',
                                onAction: _openSystemSettings,
                                actionLabel: 'Mở Cài đặt',
                              ),
                              const Divider(height: 20),
                              _PermRow(
                                title: 'Không hạn chế pin nền',
                                granted: _batteryIgnored,
                                detail: _batteryIgnored
                                    ? 'Đã tắt tối ưu pin nền.'
                                    : 'Nên tắt giới hạn pin để app nhắc ổn định.',
                                onAction: _requestBatteryIgnore,
                                actionLabel: 'Tắt giới hạn',
                              ),
                            ],
                          ],
                          const SizedBox(height: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 56),
                            child: FilledButton.tonalIcon(
                              onPressed: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                await ref
                                    .read(notificationSchedulerProvider)
                                    .showInstantTestNotification(
                                      category: ReminderCategory.medication,
                                      title: 'Uống thuốc! Uống thuốc!',
                                      body:
                                          'Đã đến giờ uống thuốc! Bấm "Đã uống xong" để tắt nhắc.',
                                    );
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Đang phát giọng nhắc "Uống thuốc! Uống thuốc!"',
                                    ),
                                  ),
                                );
                              },
                              icon: Icon(
                                LucideIcons.volume2,
                                color: palette.accentCoral,
                              ),
                              label: const Text("Thử giọng 'Uống thuốc!'"),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: OutlinedButton.icon(
                              onPressed: _openSystemSettings,
                              icon: const Icon(LucideIcons.settings),
                              label: const Text('Mở Cài đặt hệ thống'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Miễn trừ y tế & Dữ liệu',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            HealthDisclaimer.medicationDisclaimer,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.accentCoral,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 56),
                            child: OutlinedButton.icon(
                              key: const Key('meds_settings_clear_data_btn'),
                              onPressed: _clearAllLocalData,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.accentCoral,
                                side: BorderSide(color: palette.accentCoral),
                              ),
                              icon: const Icon(LucideIcons.trash2, size: 18),
                              label: const Text('Xóa dữ liệu trên máy'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PermRow extends StatelessWidget {
  const _PermRow({
    required this.title,
    required this.granted,
    required this.detail,
    required this.onAction,
    required this.actionLabel,
  });

  final String title;
  final bool granted;
  final String detail;
  final VoidCallback onAction;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor =
        granted ? const Color(0xFF15803D) : const Color(0xFFB91C1C);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              granted ? LucideIcons.circleCheck : LucideIcons.circleX,
              size: 18,
              color: statusColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
            Text(
              granted ? 'Đạt' : 'Cần bật',
              style: theme.textTheme.labelLarge?.copyWith(color: statusColor),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(detail, style: theme.textTheme.bodySmall),
        if (!granted) ...[
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: FilledButton.tonal(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ),
        ],
      ],
    );
  }
}
