// Màn hình Cài đặt đa lứa tuổi, Khóa Phụ Huynh, 9 Preset, Quyền iOS/Android chuẩn App Store, Cơ sở khoa học & Quyền riêng tư.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../application/providers.dart';
import '../../core/constants.dart';
import '../../core/time_utils.dart';
import '../../domain/entities/body_profile.dart';
import '../../domain/entities/preset_profile.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/logic/sleep_planner.dart';
import '../../domain/logic/work_meal_guide.dart';
import '../theme/app_theme.dart';
import '../widgets/parent_pin_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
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

  Future<void> _editMealTime(
    UserSettings settings,
    String title,
    String currentHhmm,
    UserSettings Function(String newHhmm) updater,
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
    await ref.read(userSettingsProvider.notifier).save(updater(formatted));
  }

  Future<void> _applyPreset(PresetId id) async {
    await ref.read(reminderControllerProvider.notifier).applyPreset(id);
    await _refreshPermissions();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã áp dụng bộ lịch "${id.displayName}"')),
      );
    }
  }

  Future<void> _editCaregiverNote(UserSettings settings) async {
    final controller = TextEditingController(text: settings.caregiverNote ?? '');
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ghi chú dặn dò người nhà'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'VD: Mẹ nhớ uống thuốc huyết áp sau ăn sáng 30 phút nhé!',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    final updated = result.isEmpty
        ? settings.copyWith(clearCaregiverNote: true)
        : settings.copyWith(caregiverNote: result);
    await ref.read(userSettingsProvider.notifier).save(updated);
  }

  Future<void> _setupOrChangePin(UserSettings settings) async {
    if (settings.parentPin != null && settings.parentPin!.isNotEmpty) {
      final verified = await ParentPinDialog.verify(
        context,
        settings.parentPin!,
        reason: 'Nhập mã PIN hiện tại để đổi mã mới.',
      );
      if (!verified || !mounted) return;
    }
    final newPin = await ParentPinDialog.create(context);
    if (newPin == null) return;
    await ref
        .read(userSettingsProvider.notifier)
        .save(settings.copyWith(parentPin: newPin));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu mã PIN Khóa Phụ Huynh.')),
      );
    }
  }

  Future<void> _clearPin(UserSettings settings) async {
    if (settings.parentPin == null || settings.parentPin!.isEmpty) return;
    final verified = await ParentPinDialog.verify(
      context,
      settings.parentPin!,
      reason: 'Nhập mã PIN hiện tại để tắt Khóa Phụ Huynh.',
    );
    if (!verified) return;
    await ref
        .read(userSettingsProvider.notifier)
        .save(settings.copyWith(clearParentPin: true));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã tắt mã PIN Khóa Phụ Huynh.')),
      );
    }
  }

  Future<void> _logout() async {
    await ref.read(authControllerProvider.notifier).logout();
    if (mounted) {
      context.go('/auth');
    }
  }

  Future<void> _clearAllLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(LucideIcons.triangleAlert, size: 32),
        title: const Text('Xóa tài khoản & toàn bộ dữ liệu?'),
        content: const Text(
          'Hành động này sẽ xóa tài khoản cục bộ hiện tại cùng toàn bộ lịch nhắc, tủ thuốc, nhật ký hoàn thành và khôi phục cài đặt mặc định. Dữ liệu chỉ lưu trên máy nên không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xóa tài khoản & dữ liệu'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final reminderRepo = ref.read(reminderRepositoryProvider);
    final medRepo = ref.read(medicationRepositoryProvider);
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final scheduler = ref.read(notificationSchedulerProvider);

    await ref.read(authControllerProvider.notifier).deleteCurrentAccount();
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
    await settingsRepo.saveUserSettings(const UserSettings());
    await settingsRepo.saveBodyProfile(const BodyProfile());
    await settingsRepo.setOnboardingCompleted(false);
    await ref.read(waterIntakeMlProvider.notifier).reset();

    ref.invalidate(userSettingsProvider);
    ref.invalidate(bodyProfileProvider);
    ref.invalidate(medicationListProvider);
    ref.invalidate(reminderControllerProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa tài khoản và toàn bộ dữ liệu trên thiết bị.'),
        ),
      );
      context.go('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(userSettingsProvider);
    final account = ref.watch(authControllerProvider).value;
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);
    final presets = WorkMealGuide.getAllPresets();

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
          final hasPin =
              settings.parentPin != null && settings.parentPin!.isNotEmpty;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                children: [
                  Container(
                    key: const Key('settings_account_card'),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: palette.bentoTodo,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'TÀI KHOẢN CỤC BỘ',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.inkSecondary,
                            letterSpacing: 0.9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          account != null &&
                                  account.displayName.trim().isNotEmpty
                              ? account.displayName.trim()
                              : 'Chưa đăng nhập tài khoản cục bộ',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: palette.inkPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (account != null &&
                            account.identifier.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            account.identifier.trim(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.inkSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: FilledButton.tonalIcon(
                            key: const Key('settings_reopen_onboarding'),
                            onPressed: () => context.push('/onboarding'),
                            icon: const Icon(LucideIcons.slidersHorizontal,
                                size: 18),
                            label: const Text(
                              'Chỉnh lại hồ sơ & Bộ lịch gợi ý',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (account != null)
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: OutlinedButton.icon(
                              key: const Key('settings_logout_button'),
                              onPressed: _logout,
                              icon: const Icon(LucideIcons.logOut, size: 18),
                              label: const Text('Đăng xuất'),
                            ),
                          )
                        else
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: OutlinedButton.icon(
                              onPressed: () => context.go('/auth'),
                              icon: const Icon(LucideIcons.logIn, size: 18),
                              label: const Text('Đăng nhập / Tạo tài khoản'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Chế độ lứa tuổi (Giao diện thích ứng)',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  ...ExperiencePersona.values.map((p) {
                    final selected = settings.personaMode == p;
                    final icon = switch (p) {
                      ExperiencePersona.standard => LucideIcons.layoutGrid,
                      ExperiencePersona.seniorEasy =>
                        LucideIcons.heartHandshake,
                      ExperiencePersona.kidsFun => LucideIcons.sparkles,
                    };
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      color: selected ? palette.bentoTodo : palette.surfaceCard,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: selected
                              ? theme.colorScheme.primary
                              : palette.cardBorder,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => ref
                            .read(userSettingsProvider.notifier)
                            .save(settings.copyWith(personaMode: p)),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Icon(
                                icon,
                                size: 24,
                                color: selected
                                    ? theme.colorScheme.primary
                                    : palette.inkSecondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.displayName,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      p.subtitle,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                Icon(
                                  LucideIcons.circleCheck,
                                  color: theme.colorScheme.primary,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            LucideIcons.shieldCheck,
                            color: palette.accentIndigo,
                          ),
                          title: const Text('Khóa Phụ Huynh (Mã PIN 4 số)'),
                          subtitle: Text(
                            hasPin
                                ? 'Đang bật — bảo vệ sửa/xóa lịch và thuốc của bé.'
                                : 'Chưa đặt — hữu ích khi dùng chế độ Trẻ em.',
                          ),
                          trailing: Wrap(
                            spacing: 6,
                            children: [
                              TextButton(
                                onPressed: () => _setupOrChangePin(settings),
                                child: Text(hasPin ? 'Đổi PIN' : 'Đặt PIN'),
                              ),
                              if (hasPin)
                                TextButton(
                                  onPressed: () => _clearPin(settings),
                                  child: const Text('Tắt'),
                                ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            LucideIcons.stickyNote,
                            color: palette.accentButter,
                          ),
                          title: const Text('Ghi chú dặn dò người nhà'),
                          subtitle: Text(
                            settings.caregiverNote != null &&
                                    settings.caregiverNote!.isNotEmpty
                                ? settings.caregiverNote!
                                : 'Chưa có — hiển thị nổi bật trên màn hình Hôm nay.',
                          ),
                          trailing: const Icon(LucideIcons.pencil, size: 18),
                          onTap: () => _editCaregiverNote(settings),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Bộ lịch mẫu theo đối tượng (9 Presets)',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Chọn nhanh 1 trong 9 bộ lịch khoa học theo độ tuổi và nhịp sinh hoạt:',
                  ),
                  const SizedBox(height: 10),
                  ...presets.map((preset) {
                    final selected = settings.selectedPreset == preset.id.id;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: selected
                              ? theme.colorScheme.primary
                              : palette.cardBorder,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    preset.name,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  Chip(
                                    label: const Text('Đang dùng'),
                                    backgroundColor:
                                        theme.colorScheme.primaryContainer,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(preset.description),
                            const SizedBox(height: 10),
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: () => _applyPreset(preset.id),
                                  child: Text(
                                    selected
                                        ? 'Áp dụng lại mẫu này'
                                        : 'Chọn mẫu ${preset.name}',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  Text(
                    'Giờ ăn mặc định & Chu kỳ uống nước',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          title: const Text('Bữa sáng'),
                          trailing: Text(
                            settings.breakfastTime,
                            style: theme.textTheme.titleMedium,
                          ),
                          onTap: () => _editMealTime(
                            settings,
                            'Bữa sáng',
                            settings.breakfastTime,
                            (v) => settings.copyWith(breakfastTime: v),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          title: const Text('Bữa trưa'),
                          trailing: Text(
                            settings.lunchTime,
                            style: theme.textTheme.titleMedium,
                          ),
                          onTap: () => _editMealTime(
                            settings,
                            'Bữa trưa',
                            settings.lunchTime,
                            (v) => settings.copyWith(lunchTime: v),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          title: const Text('Bữa phụ chiều'),
                          trailing: Text(
                            settings.afternoonSnackTime,
                            style: theme.textTheme.titleMedium,
                          ),
                          onTap: () => _editMealTime(
                            settings,
                            'Bữa phụ chiều',
                            settings.afternoonSnackTime,
                            (v) => settings.copyWith(afternoonSnackTime: v),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          title: const Text('Bữa tối'),
                          trailing: Text(
                            settings.dinnerTime,
                            style: theme.textTheme.titleMedium,
                          ),
                          onTap: () => _editMealTime(
                            settings,
                            'Bữa tối',
                            settings.dinnerTime,
                            (v) => settings.copyWith(dinnerTime: v),
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Chu kỳ nhắc uống nước: ${settings.waterIntervalMin} phút',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [60, 75, 90, 105, 120]
                                    .map(
                                      (m) => ChoiceChip(
                                        label: Text('$m phút'),
                                        selected:
                                            settings.waterIntervalMin == m,
                                        onSelected: (_) async {
                                          await ref
                                              .read(
                                                  userSettingsProvider.notifier)
                                              .save(
                                                settings.copyWith(
                                                  waterIntervalMin: m,
                                                ),
                                              );
                                          await ref
                                              .read(reminderControllerProvider
                                                  .notifier)
                                              .rescheduleAll();
                                        },
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Giao diện sáng / tối',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Theo hệ thống'),
                        selected: themeMode == ThemeMode.system,
                        onSelected: (_) => ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(ThemeMode.system),
                      ),
                      ChoiceChip(
                        label: const Text('Chế độ sáng'),
                        selected: themeMode == ThemeMode.light,
                        onSelected: (_) => ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(ThemeMode.light),
                      ),
                      ChoiceChip(
                        label: const Text('Chế độ tối'),
                        selected: themeMode == ThemeMode.dark,
                        onSelected: (_) => ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(ThemeMode.dark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _isIos
                        ? 'Quyền Thông báo trên iPhone / iPad'
                        : 'Trạng thái Quyền & Tối ưu pin',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_loadingPerms)
                            const LinearProgressIndicator()
                          else ...[
                            _PermissionStatusRow(
                              title: 'Quyền thông báo',
                              granted: _notifGranted,
                              detail: _notifGranted
                                  ? 'Đang bật — ứng dụng có thể hiển thị nhắc nhở đúng giờ.'
                                  : 'Chưa bật — bấm "Xin quyền" hoặc mở Cài đặt hệ thống.',
                              onAction: _requestNotificationPerm,
                              actionLabel: 'Xin quyền',
                            ),
                            if (_isIos) ...[
                              const Divider(height: 20),
                              Text(
                                'Hướng dẫn đảm bảo nhận nhắc nhở trên iOS',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                '• Bật Thông báo trên Màn hình khóa (Lock Screen), Trung tâm thông báo và Biểu ngữ.\n'
                                '• Bật Thông báo nhạy cảm thời gian (Time Sensitive) trong Cài đặt → Thông báo → Nhắc Nhở để lịch uống thuốc vẫn hiển thị khi bật Chế độ Tập trung (Focus).',
                              ),
                            ] else ...[
                              const Divider(height: 20),
                              _PermissionStatusRow(
                                title: 'Báo thức chính xác (Exact Alarm)',
                                granted: _exactAlarmGranted,
                                detail: _exactAlarmGranted
                                    ? 'Đã cấp — thông báo reo đúng từng phút.'
                                    : 'Chưa cấp — app tự chuyển sang chế độ gần đúng (có thể lệch vài phút).',
                                onAction: _openSystemSettings,
                                actionLabel: 'Mở Cài đặt',
                              ),
                              const Divider(height: 20),
                              _PermissionStatusRow(
                                title: 'Tối ưu pin (Không hạn chế nền)',
                                granted: _batteryIgnored,
                                detail: _batteryIgnored
                                    ? 'Đã tắt tối ưu pin — lịch chạy bền bỉ hơn khi tắt app.'
                                    : 'Máy đang giới hạn pin nền — nên chọn "Không hạn chế" (Unrestricted).',
                                onAction: _requestBatteryIgnore,
                                actionLabel: 'Tắt giới hạn',
                              ),
                            ],
                          ],
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: _openSystemSettings,
                              icon: const Icon(LucideIcons.settings),
                              label: const Text('Mở Cài đặt ứng dụng hệ thống'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!_isIos) ...[
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hướng dẫn giữ thông báo ổn định theo hãng máy',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '• Samsung: Cài đặt → Pin → Giới hạn sử dụng nền → Không đưa app vào Sleeping/Deep Sleeping.\n'
                              '• Xiaomi / HyperOS: Bật Tự khởi chạy (Autostart) và chọn Tiết kiệm pin = Không hạn chế.\n'
                              '• Oppo / Vivo: Cho phép chạy nền và khóa app trong trình đa nhiệm.',
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Clipboard.setData(
                                    const ClipboardData(
                                      text: 'https://dontkillmyapp.com',
                                    ),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Đã sao chép liên kết https://dontkillmyapp.com',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(LucideIcons.link),
                                label: const Text('Sao chép dontkillmyapp.com'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Cơ sở Khoa học & Miễn trừ Y tế',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...HealthDisclaimer.references.map(
                            (refItem) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    refItem.title,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    refItem.organization,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: palette.accentBlue,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    refItem.summary,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      onPressed: () {
                                        Clipboard.setData(
                                          ClipboardData(text: refItem.url),
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Đã sao chép nguồn: ${refItem.url}',
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(LucideIcons.copy,
                                          size: 14),
                                      label: const Text('Sao chép liên kết'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(),
                          const SizedBox(height: 8),
                          Text(
                            HealthDisclaimer.text,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            HealthDisclaimer.medicationDisclaimer,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.accentCoral,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Quyền riêng tư & Dữ liệu thiết bị',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                LucideIcons.shieldCheck,
                                color: palette.accentSage,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Chính sách Quyền riêng tư (100% Offline)',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Nhắc Nhở hoạt động hoàn toàn ngoại tuyến. Mọi thông tin lịch trình, tủ thuốc, chiều cao, cân nặng và thói quen chỉ lưu cục bộ trên máy của bạn; không tạo tài khoản, không theo dõi quảng cáo và không gửi dữ liệu ra máy chủ ngoài.',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                key: const Key('settings_delete_account_button'),
                                onPressed: _clearAllLocalData,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: palette.accentCoral,
                                  side: BorderSide(color: palette.accentCoral),
                                ),
                                icon: const Icon(LucideIcons.trash2, size: 18),
                                label: const Text(
                                  'Xóa tài khoản & toàn bộ dữ liệu',
                                  textAlign: TextAlign.center,
                                ),
                              ),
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

class _PermissionStatusRow extends StatelessWidget {
  const _PermissionStatusRow({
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
              child: Text(
                title,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Text(
              granted ? 'Đạt' : 'Cần bật',
              style: theme.textTheme.labelLarge?.copyWith(color: statusColor),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(detail, style: theme.textTheme.bodySmall),
        if (!granted) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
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
