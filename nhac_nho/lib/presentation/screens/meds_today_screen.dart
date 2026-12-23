// Màn hình Uống thuốc hôm nay dành riêng cho người lớn tuổi (chữ to, tương phản AAA, chống uống nhầm liều).

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../domain/entities/completion_log.dart';
import '../../domain/entities/medication_item.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/logic/medication_planner.dart';
import '../../domain/logic/sleep_planner.dart';
import '../theme/app_theme.dart';
import '../widgets/medication_form_sheet.dart';
import '../widgets/pill_visual_badge.dart';

class MedsTodayScreen extends ConsumerWidget {
  const MedsTodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(reminderControllerProvider);
    final meds = ref.watch(medicationListProvider).value ?? const [];
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();
    final palette = BentoPalette.of(context, persona: settings.personaMode);
    final theme = Theme.of(context);

    final medById = <int, MedicationItem>{
      for (final m in meds)
        if (m.id != null) m.id!: m,
    };

    return Scaffold(
      body: SafeArea(
        child: stateAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Không tải được lịch uống thuốc: $err'),
            ),
          ),
          data: (state) {
            final medReminders = state.todayReminders
                .where((r) => r.enabled && r.category == ReminderCategory.medication)
                .toList();

            final pendingMeds = medReminders
                .where((r) => r.id == null || state.todayLogs[r.id!] != CompletionStatus.done)
                .toList();

            final morning = medReminders.where((r) => r.hour < 11).toList();
            final noon =
                medReminders.where((r) => r.hour >= 11 && r.hour < 14).toList();
            final afternoon =
                medReminders.where((r) => r.hour >= 14 && r.hour < 18).toList();
            final evening = medReminders.where((r) => r.hour >= 18).toList();

            final lowStockMeds = meds.where((m) => m.isLowStock).toList();

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                  children: [
                    _MedsTodayHeader(
                      palette: palette,
                      onAddMedication: () => MedicationFormSheet.show(context),
                      onTestVoice: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await ref
                            .read(notificationSchedulerProvider)
                            .showInstantTestNotification(
                              category: ReminderCategory.medication,
                              title: 'Uống thuốc! Uống thuốc!',
                              body:
                                  'Đã đến giờ uống thuốc! Bấm "Đã uống xong" để tắt nhắc hoặc "Uống sau (mỗi 5p)".',
                            );
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Đang phát giọng nhắc "Uống thuốc! Uống thuốc!"',
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    if (medReminders.isEmpty)
                      _EmptyMedsCard(
                        palette: palette,
                        onAddMedication: () => MedicationFormSheet.show(context),
                      )
                    else if (pendingMeds.isEmpty)
                      _AllDoneHeroCard(
                        palette: palette,
                        totalCount: medReminders.length,
                      )
                    else
                      _NextDoseHeroCard(
                        reminder: pendingMeds.first,
                        medItem: pendingMeds.first.medicationId != null
                            ? medById[pendingMeds.first.medicationId!]
                            : null,
                        palette: palette,
                        onConfirmDone: () async {
                          final id = pendingMeds.first.id;
                          if (id == null) return;
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .markStatusForDate(
                                id,
                                CompletionStatus.done,
                                DateTime.now(),
                              );
                        },
                        onSnooze5Min: () async {
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .snoozeMedicationEvery5Min(pendingMeds.first);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Sẽ nhắc lại sau 5 phút cho đến khi bạn bấm Đã uống.',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    if (morning.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _PeriodSection(
                        title: 'Buổi sáng',
                        icon: LucideIcons.sunrise,
                        reminders: morning,
                        medById: medById,
                        todayLogs: state.todayLogs,
                        todayCompletedTimes: state.todayCompletedTimes,
                        palette: palette,
                        onToggleDone: (r) async {
                          if (r.id == null) return;
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .markStatusForDate(
                                r.id!,
                                CompletionStatus.done,
                                DateTime.now(),
                              );
                        },
                        onSnooze5Min: (r) async {
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .snoozeMedicationEvery5Min(r);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Đã hẹn nhắc lại sau 5 phút.'),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                    if (noon.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _PeriodSection(
                        title: 'Buổi trưa',
                        icon: LucideIcons.sun,
                        reminders: noon,
                        medById: medById,
                        todayLogs: state.todayLogs,
                        todayCompletedTimes: state.todayCompletedTimes,
                        palette: palette,
                        onToggleDone: (r) async {
                          if (r.id == null) return;
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .markStatusForDate(
                                r.id!,
                                CompletionStatus.done,
                                DateTime.now(),
                              );
                        },
                        onSnooze5Min: (r) async {
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .snoozeMedicationEvery5Min(r);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Đã hẹn nhắc lại sau 5 phút.'),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                    if (afternoon.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _PeriodSection(
                        title: 'Buổi chiều',
                        icon: LucideIcons.cloudSun,
                        reminders: afternoon,
                        medById: medById,
                        todayLogs: state.todayLogs,
                        todayCompletedTimes: state.todayCompletedTimes,
                        palette: palette,
                        onToggleDone: (r) async {
                          if (r.id == null) return;
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .markStatusForDate(
                                r.id!,
                                CompletionStatus.done,
                                DateTime.now(),
                              );
                        },
                        onSnooze5Min: (r) async {
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .snoozeMedicationEvery5Min(r);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Đã hẹn nhắc lại sau 5 phút.'),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                    if (evening.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _PeriodSection(
                        title: 'Buổi tối',
                        icon: LucideIcons.moon,
                        reminders: evening,
                        medById: medById,
                        todayLogs: state.todayLogs,
                        todayCompletedTimes: state.todayCompletedTimes,
                        palette: palette,
                        onToggleDone: (r) async {
                          if (r.id == null) return;
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .markStatusForDate(
                                r.id!,
                                CompletionStatus.done,
                                DateTime.now(),
                              );
                        },
                        onSnooze5Min: (r) async {
                          await ref
                              .read(reminderControllerProvider.notifier)
                              .snoozeMedicationEvery5Min(r);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Đã hẹn nhắc lại sau 5 phút.'),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                    const SizedBox(height: 24),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: FilledButton.tonalIcon(
                        key: const Key('meds_today_caregiver_report_btn'),
                        onPressed: () async {
                          final summary =
                              MedicationPlanner.formatCaregiverDailySummary(
                            date: DateTime.now(),
                            dayReminders: state.todayReminders,
                            logs: state.todayLogs,
                            lowStockMeds: lowStockMeds,
                          );
                          await Clipboard.setData(ClipboardData(text: summary));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Đã sao chép báo cáo uống thuốc! Bạn có thể dán gửi cho con cháu qua Zalo / Tin nhắn.',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(LucideIcons.share2),
                        label: Text(
                          'Gửi báo cáo uống thuốc cho con cháu',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MedsTodayHeader extends StatelessWidget {
  const _MedsTodayHeader({
    required this.palette,
    required this.onAddMedication,
    required this.onTestVoice,
  });

  final BentoPalette palette;
  final VoidCallback onAddMedication;
  final VoidCallback onTestVoice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Uống thuốc hôm nay',
          style: theme.textTheme.headlineMedium?.copyWith(
            color: palette.inkPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FilledButton.icon(
                onPressed: onAddMedication,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('+ Thêm thuốc'),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FilledButton.tonalIcon(
                onPressed: onTestVoice,
                icon: Icon(
                  LucideIcons.volume2,
                  size: 18,
                  color: palette.accentCoral,
                ),
                label: const Text("Thử giọng 'Uống thuốc!'"),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyMedsCard extends StatelessWidget {
  const _EmptyMedsCard({
    required this.palette,
    required this.onAddMedication,
  });

  final BentoPalette palette;
  final VoidCallback onAddMedication;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.bentoTodo,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.pill, size: 30, color: palette.accentCoral),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Chưa có lịch uống thuốc hôm nay',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: palette.inkPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Bấm "+ Thêm thuốc" để cài lịch uống theo bữa sáng, trưa, tối và nhận giọng nhắc đúng giờ.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: palette.inkSecondary,
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: FilledButton.icon(
              onPressed: onAddMedication,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Thêm thuốc đầu tiên'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AllDoneHeroCard extends StatelessWidget {
  const _AllDoneHeroCard({
    required this.palette,
    required this.totalCount,
  });

  final BentoPalette palette;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: palette.accentSageSoft,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.accentSage, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.circleCheck,
            size: 40,
            color: palette.accentSage,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hôm nay đã uống đủ thuốc!',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: palette.inkPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Đã hoàn thành $totalCount/$totalCount cữ thuốc trong ngày. Hãy nghỉ ngơi và uống đủ nước nhé.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: palette.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NextDoseHeroCard extends StatelessWidget {
  const _NextDoseHeroCard({
    required this.reminder,
    required this.medItem,
    required this.palette,
    required this.onConfirmDone,
    required this.onSnooze5Min,
  });

  final Reminder reminder;
  final MedicationItem? medItem;
  final BentoPalette palette;
  final VoidCallback onConfirmDone;
  final VoidCallback onSnooze5Min;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeStr = ClockTime(reminder.hour, reminder.minute).format24h();
    final form = medItem?.form ?? MedicationForm.tablet;
    final pillColor = medItem?.pillColor ?? PillColor.coral;
    final medName = medItem?.name ?? reminder.title;
    final dosageAndForm = medItem != null
        ? '${medItem!.dosageText} · ${form.displayName}'
        : form.displayName;
    final timingBadge = medItem != null
        ? medItem!.mealTiming.shortBadge
        : (reminder.mealTiming != null
            ? MedicationMealTiming.fromString(reminder.mealTiming).shortBadge
            : 'THEO LỊCH');
    final doctorNote = medItem?.doctorNote?.trim().isNotEmpty == true
        ? medItem!.doctorNote!.trim()
        : (reminder.note?.trim().isNotEmpty == true
            ? reminder.note!.trim()
            : null);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.bentoCalendar,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.accentCoral, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'CỮ THUỐC SẮP TỚI',
            style: theme.textTheme.labelLarge?.copyWith(
              color: palette.accentCoral,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PillVisualBadge(
                form: form,
                pillColor: pillColor,
                size: 64,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timeStr,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: palette.accentCoral,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      medName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dosageAndForm,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: palette.inkSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: palette.surfaceCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.accentCoral),
                ),
                child: Text(
                  timingBadge,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: palette.inkPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (doctorNote != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.surfaceCard,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                doctorNote,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.inkPrimary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: FilledButton.icon(
              onPressed: onConfirmDone,
              style: FilledButton.styleFrom(
                backgroundColor: palette.accentSage,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(LucideIcons.check),
              label: const Text(
                'ĐÃ UỐNG ĐÚNG LIỀU',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: OutlinedButton.icon(
              onPressed: onSnooze5Min,
              icon: const Icon(LucideIcons.alarmClock),
              label: const Text(
                'UỐNG SAU (NHẮC 5 PHÚT)',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodSection extends StatelessWidget {
  const _PeriodSection({
    required this.title,
    required this.icon,
    required this.reminders,
    required this.medById,
    required this.todayLogs,
    required this.todayCompletedTimes,
    required this.palette,
    required this.onToggleDone,
    required this.onSnooze5Min,
  });

  final String title;
  final IconData icon;
  final List<Reminder> reminders;
  final Map<int, MedicationItem> medById;
  final Map<int, CompletionStatus> todayLogs;
  final Map<int, String> todayCompletedTimes;
  final BentoPalette palette;
  final Future<void> Function(Reminder reminder) onToggleDone;
  final Future<void> Function(Reminder reminder) onSnooze5Min;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 22, color: palette.inkPrimary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: palette.inkPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...reminders.map((r) {
          final med = r.medicationId != null ? medById[r.medicationId!] : null;
          final isDone =
              r.id != null && todayLogs[r.id!] == CompletionStatus.done;
          final completedTime =
              r.id != null ? (todayCompletedTimes[r.id!] ?? '') : '';
          return _DoseCard(
            reminder: r,
            medItem: med,
            isDone: isDone,
            completedTime: completedTime,
            palette: palette,
            onToggleDone: () => onToggleDone(r),
            onSnooze5Min: () => onSnooze5Min(r),
          );
        }),
      ],
    );
  }
}

class _DoseCard extends StatelessWidget {
  const _DoseCard({
    required this.reminder,
    required this.medItem,
    required this.isDone,
    required this.completedTime,
    required this.palette,
    required this.onToggleDone,
    required this.onSnooze5Min,
  });

  final Reminder reminder;
  final MedicationItem? medItem;
  final bool isDone;
  final String completedTime;
  final BentoPalette palette;
  final VoidCallback onToggleDone;
  final VoidCallback onSnooze5Min;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeStr = ClockTime(reminder.hour, reminder.minute).format24h();
    final form = medItem?.form ?? MedicationForm.tablet;
    final pillColor = medItem?.pillColor ?? PillColor.coral;
    final medName = medItem?.name ?? reminder.title;
    final dosageText = medItem?.dosageText ?? form.displayName;
    final timingBadge = medItem != null
        ? medItem!.mealTiming.shortBadge
        : (reminder.mealTiming != null
            ? MedicationMealTiming.fromString(reminder.mealTiming).shortBadge
            : 'THEO LỊCH');
    final doneText = completedTime.isNotEmpty
        ? 'ĐÃ UỐNG LÚC $completedTime'
        : 'ĐÃ UỐNG';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDone ? palette.accentSageSoft : palette.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isDone ? palette.accentSage : palette.cardBorder,
          width: isDone ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PillVisualBadge(
                  form: form,
                  pillColor: pillColor,
                  size: 52,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        timeStr,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: isDone
                              ? palette.accentSage
                              : palette.accentCoral,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        medName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: palette.inkPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dosageText,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.inkSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: palette.bentoTodo,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: Text(
                    timingBadge,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: palette.inkPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (isDone) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: palette.accentSage,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.circleCheck,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        doneText,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: TextButton.icon(
                    onPressed: onToggleDone,
                    icon: const Icon(LucideIcons.rotateCcw, size: 18),
                    label: const Text('Hoàn tác'),
                  ),
                ),
              ),
            ] else ...[
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: FilledButton.icon(
                  onPressed: onToggleDone,
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accentSage,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(LucideIcons.check),
                  label: const Text('ĐÃ UỐNG', textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: OutlinedButton.icon(
                  onPressed: onSnooze5Min,
                  icon: const Icon(LucideIcons.alarmClock),
                  label: const Text(
                    'NHẮC LẠI 5P',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
