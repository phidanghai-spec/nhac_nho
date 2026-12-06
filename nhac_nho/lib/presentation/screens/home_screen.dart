// Màn hình Hôm nay đa lứa tuổi: Bento Editorial (Tiêu chuẩn), Hero Card an toàn (Lớn tuổi) & Bảng Nhiệm Vụ (Trẻ em).

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../application/reminder_controller.dart';
import '../../core/time_utils.dart';
import '../../domain/entities/body_profile.dart';
import '../../domain/entities/completion_log.dart';
import '../../domain/entities/medication_item.dart';
import '../../domain/entities/preset_profile.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/logic/body_nutrition_analyzer.dart';
import '../../domain/logic/habit_stats_calculator.dart';
import '../../domain/logic/medication_planner.dart';
import '../../domain/logic/sleep_planner.dart';
import '../../domain/logic/work_meal_guide.dart';
import '../theme/app_theme.dart';
import '../theme/category_style.dart';
import '../widgets/parent_pin_dialog.dart';
import '../widgets/pill_visual_badge.dart';
import '../widgets/reminder_card.dart';
import '../widgets/shopping_list_sheet.dart';
import 'smart_planner_sheet.dart';

enum _HomeFilter { all, meds, tasks, routines }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  _HomeFilter _filter = _HomeFilter.all;
  bool _monthExpanded = false;
  final Map<int, int> _mealVariantCounters = {};

  Future<void> _openSmartPlanner() async {
    final applied = await SmartPlannerSheet.show(context);
    if (applied == true && mounted) {
      setState(() => _filter = _HomeFilter.all);
    }
  }

  Future<void> _switchPersona(
    UserSettings settings,
    ExperiencePersona target,
  ) async {
    if (settings.personaMode == target) return;
    await ref
        .read(userSettingsProvider.notifier)
        .save(settings.copyWith(personaMode: target));
  }

  Future<bool> _verifyParentPinIfRequired(
    UserSettings settings, {
    required bool forceIfKids,
    required String reason,
  }) async {
    if (!forceIfKids) return true;
    if (settings.personaMode == ExperiencePersona.kidsFun &&
        settings.parentPin != null &&
        settings.parentPin!.isNotEmpty) {
      return ParentPinDialog.verify(
        context,
        settings.parentPin!,
        reason: reason,
      );
    }
    return true;
  }

  Future<void> _snooze15m(Reminder reminder) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(notificationSchedulerProvider).scheduleSnooze(
            reminderId: reminder.id ?? reminder.hashCode,
            title: reminder.title,
            body: reminder.note,
            categoryId: reminder.category.name,
            delay: const Duration(minutes: 15),
          );
    } catch (_) {}
    messenger.showSnackBar(
      SnackBar(
        content: Text('Đã hẹn nhắc lại "${reminder.title}" sau 15 phút.'),
      ),
    );
  }

  Future<void> _snoozeMedication5m(Reminder reminder) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref
        .read(reminderControllerProvider.notifier)
        .snoozeMedicationEvery5Min(reminder);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Sẽ nhắc lại "${reminder.title}" mỗi 5 phút cho đến khi bạn bấm Đã uống.',
        ),
      ),
    );
  }

  Future<void> _copyCaregiverReport({
    required DateTime date,
    required List<Reminder> dayReminders,
    required Map<int, CompletionStatus> logs,
    required List<MedicationItem> meds,
  }) async {
    final lowStockMeds = meds.where((m) => m.isLowStock).toList();
    final summary = MedicationPlanner.formatCaregiverDailySummary(
      date: date,
      dayReminders: dayReminders,
      logs: logs,
      lowStockMeds: lowStockMeds,
    );
    await Clipboard.setData(ClipboardData(text: summary));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Đã sao chép báo cáo sức khỏe hôm nay — dán vào Zalo / Tin nhắn để gửi cho con cháu!',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(reminderControllerProvider);
    final selectedDate = ref.watch(selectedHomeDateProvider);
    final selectedDateKey = HabitStatsCalculator.formatDateKey(selectedDate);
    final logsForSelectedAsync =
        ref.watch(dateCompletionLogsProvider(selectedDateKey));
    final bodyProfile =
        ref.watch(bodyProfileProvider).value ?? const BodyProfile();
    final userSettings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();
    final medications =
        ref.watch(medicationListProvider).value ?? const <MedicationItem>[];
    final waterMl = ref.watch(waterIntakeMlProvider);
    final currentAccount = ref.watch(authControllerProvider).value;
    final displayName = currentAccount?.displayName.trim() ?? '';
    final appBarTitle =
        displayName.isNotEmpty ? 'Chào $displayName' : 'Hôm nay';

    final persona = userSettings.personaMode;
    final palette = BentoPalette.of(context, persona: persona);
    final medById = {
      for (final m in medications)
        if (m.id != null) m.id!: m,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          appBarTitle,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Semantics(
            label: 'Thêm nhắc nhở thủ công',
            button: true,
            child: IconButton(
              onPressed: () async {
                final ok = await _verifyParentPinIfRequired(
                  userSettings,
                  forceIfKids: true,
                  reason: 'Nhập mã PIN phụ huynh để thêm nhắc nhở mới.',
                );
                if (ok && context.mounted) {
                  await context.push('/reminder/new');
                }
              },
              icon: const Icon(LucideIcons.plus),
              tooltip: 'Thêm nhắc nhở',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ),
          Semantics(
            label: 'Xem báo cáo thói quen',
            button: true,
            child: IconButton(
              onPressed: () => context.go('/stats'),
              icon: const Icon(LucideIcons.chartPie),
              tooltip: 'Báo cáo',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ),
        ],
      ),
      floatingActionButton: persona == ExperiencePersona.seniorEasy
          ? null
          : FloatingActionButton.extended(
              onPressed: _openSmartPlanner,
              icon: const Icon(LucideIcons.sparkles),
              label: Text(
                persona == ExperiencePersona.kidsFun
                    ? 'Xếp lịch vui'
                    : 'Lập lịch thông minh',
              ),
            ),
      body: asyncState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Không tải được lịch nhắc: $err'),
          ),
        ),
        data: (state) {
          if (state.allReminders.isEmpty) {
            if (state.hasCompletedOnboarding) {
              return _MinimalEmptyRemindersView(
                palette: palette,
                onOpenSmartPlanner: _openSmartPlanner,
                onCreateManual: () => context.push('/reminder/new'),
              );
            }
            return _EmptyOnboardingView(
              onSelectPreset: (presetId) async {
                await ref
                    .read(reminderControllerProvider.notifier)
                    .applyPreset(presetId);
              },
              onOpenSmartPlanner: _openSmartPlanner,
              onCreateManual: () => context.push('/reminder/new'),
            );
          }

          final now = ref.watch(currentTimeProvider)();
          final todayOnly = DateTime(now.year, now.month, now.day);
          final isToday = selectedDate == todayOnly;

          final allDayReminders = state.allReminders
              .where((r) => r.isScheduledForDate(selectedDate))
              .toList()
            ..sort((a, b) {
              final h = a.hour.compareTo(b.hour);
              if (h != 0) return h;
              final m = a.minute.compareTo(b.minute);
              if (m != 0) return m;
              return a.priority.compareTo(b.priority);
            });

          final dayReminders = allDayReminders.where((r) {
            if (_filter == _HomeFilter.meds) {
              return r.category == ReminderCategory.medication;
            }
            if (_filter == _HomeFilter.tasks) return !r.isRoutine;
            if (_filter == _HomeFilter.routines) return r.isRoutine;
            return true;
          }).toList();

          final logsMap = isToday
              ? state.todayLogs
              : (logsForSelectedAsync.value ?? const <int, CompletionStatus>{});

          final sleepPlan = SleepPlanner.calculate(
            wakeTime: ClockTime.parse(userSettings.wakeTime),
            sleepHours: userSettings.sleepHours,
            fallAsleepBufferMin: userSettings.fallAsleepBufferMin,
            windDownMin: userSettings.windDownMin,
            dinnerCutoffHours: userSettings.dinnerCutoffHours,
            caffeineCutoffHours: userSettings.caffeineCutoffHours,
          );
          final nutritionReport = BodyNutritionAnalyzer.analyze(
            bodyProfile,
            wakeTime: sleepPlan.wakeTime,
            bedtime: sleepPlan.bedtime,
          );

          final medRemindersToday = allDayReminders
              .where((r) => r.enabled && r.category == ReminderCategory.medication)
              .toList();
          final medsDoneToday = medRemindersToday
              .where((r) => r.id != null && logsMap[r.id] == CompletionStatus.done)
              .length;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(reminderControllerProvider);
              ref.invalidate(medicationListProvider);
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
                      children: [
                        _PersonaQuickSwitcher(
                          current: persona,
                          palette: palette,
                          onSelect: (p) => _switchPersona(userSettings, p),
                        ),
                        const SizedBox(height: 12),
                        if (persona == ExperiencePersona.seniorEasy)
                          ..._buildSeniorBody(
                            context: context,
                            now: now,
                            selectedDate: selectedDate,
                            allDayReminders: allDayReminders,
                            logsMap: logsMap,
                            medById: medById,
                            medications: medications,
                            settings: userSettings,
                            palette: palette,
                          )
                        else if (persona == ExperiencePersona.kidsFun)
                          ..._buildKidsBody(
                            context: context,
                            state: state,
                            selectedDate: selectedDate,
                            dayReminders: allDayReminders,
                            logsMap: logsMap,
                            medById: medById,
                            settings: userSettings,
                            palette: palette,
                            profile: bodyProfile,
                          )
                        else
                          ..._buildStandardBody(
                            context: context,
                            now: now,
                            todayOnly: todayOnly,
                            selectedDate: selectedDate,
                            state: state,
                            dayReminders: dayReminders,
                            logsMap: logsMap,
                            medById: medById,
                            medsDone: medsDoneToday,
                            medsTotal: medRemindersToday.length,
                            waterMl: waterMl,
                            waterTargetMl: nutritionReport.dailyWaterMl,
                            sleepPlan: sleepPlan,
                            settings: userSettings,
                            profile: bodyProfile,
                            palette: palette,
                            isWide: isWide,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildStandardBody({
    required BuildContext context,
    required DateTime now,
    required DateTime todayOnly,
    required DateTime selectedDate,
    required ReminderState state,
    required List<Reminder> dayReminders,
    required Map<int, CompletionStatus> logsMap,
    required Map<int, MedicationItem> medById,
    required int medsDone,
    required int medsTotal,
    required int waterMl,
    required int waterTargetMl,
    required SleepPlanResult sleepPlan,
    required UserSettings settings,
    required BodyProfile profile,
    required BentoPalette palette,
    required bool isWide,
  }) {
    final morning = <Reminder>[];
    final noon = <Reminder>[];
    final afternoon = <Reminder>[];
    final evening = <Reminder>[];

    for (final r in dayReminders) {
      final mins = r.hour * 60 + r.minute;
      if (mins >= 5 * 60 && mins < 11 * 60 + 30) {
        morning.add(r);
      } else if (mins >= 11 * 60 + 30 && mins < 14 * 60) {
        noon.add(r);
      } else if (mins >= 14 * 60 && mins < 18 * 60) {
        afternoon.add(r);
      } else {
        evening.add(r);
      }
    }

    final progressBento = _ProgressBentoCard(
      state: state,
      palette: palette,
    );
    final habitsBento = _DailyHabitsBentoCard(
      medsDone: medsDone,
      medsTotal: medsTotal,
      waterMl: waterMl,
      waterTargetMl: waterTargetMl,
      bedtimeStr: sleepPlan.bedtime.format24h(),
      palette: palette,
      onAddWater: () => ref.read(waterIntakeMlProvider.notifier).addWater(200),
      onOpenMeds: () => context.go('/meds'),
    );

    return [
      _CalendarBentoBlock(
        today: todayOnly,
        selectedDate: selectedDate,
        expanded: _monthExpanded,
        palette: palette,
        onToggleExpanded: () => setState(() => _monthExpanded = !_monthExpanded),
        onSelect: (d) =>
            ref.read(selectedHomeDateProvider.notifier).selectDate(d),
      ),
      const SizedBox(height: 12),
      _NotificationStatusBanner(
        now: now,
        todayReminders: state.todayReminders,
        pendingCount: ref.watch(pendingNotificationsCountProvider).value ??
            state.todayTotalEnabled,
        palette: palette,
        onTapDetails: () =>
            _showScheduledQueueSheet(context, state.todayReminders),
        onTestNotification: () async {
          final messenger = ScaffoldMessenger.of(context);
          await ref
              .read(notificationSchedulerProvider)
              .showInstantTestNotification();
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Đã gửi thông báo nhắc nhở mẫu!'),
            ),
          );
        },
      ),
      const SizedBox(height: 12),
      if (isWide)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: progressBento),
            const SizedBox(width: 12),
            Expanded(child: habitsBento),
          ],
        )
      else ...[
        progressBento,
        const SizedBox(height: 12),
        habitsBento,
      ],
      if (settings.caregiverNote != null &&
          settings.caregiverNote!.trim().isNotEmpty) ...[
        const SizedBox(height: 12),
        _CaregiverNoteBento(
          note: settings.caregiverNote!.trim(),
          palette: palette,
        ),
      ],
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ChoiceChip(
            label: const Text('Tất cả'),
            selected: _filter == _HomeFilter.all,
            onSelected: (_) => setState(() => _filter = _HomeFilter.all),
          ),
          ChoiceChip(
            avatar: Icon(LucideIcons.pill, size: 15, color: palette.accentCoral),
            label: const Text('Thuốc'),
            selected: _filter == _HomeFilter.meds,
            onSelected: (_) => setState(() => _filter = _HomeFilter.meds),
          ),
          ChoiceChip(
            label: const Text('Công việc'),
            selected: _filter == _HomeFilter.tasks,
            onSelected: (_) => setState(() => _filter = _HomeFilter.tasks),
          ),
          ChoiceChip(
            label: const Text('Thói quen'),
            selected: _filter == _HomeFilter.routines,
            onSelected: (_) => setState(() => _filter = _HomeFilter.routines),
          ),
          ActionChip(
            avatar: const Icon(LucideIcons.shoppingBasket, size: 16),
            label: const Text('Đi chợ'),
            onPressed: () => ShoppingListSheet.show(context, dayReminders),
          ),
        ],
      ),
      const SizedBox(height: 16),
      if (dayReminders.isEmpty)
        const _SectionEmptyHint(
          message: 'Không có mốc nhắc nào trong ngày này theo bộ lọc hiện tại.',
        )
      else ...[
        if (morning.isNotEmpty)
          ..._buildPeriodTimeline(
            context: context,
            icon: LucideIcons.sunrise,
            title: 'Buổi sáng (05:00 – 11:30)',
            items: morning,
            logsMap: logsMap,
            selectedDate: selectedDate,
            profile: profile,
            medById: medById,
            settings: settings,
          ),
        if (noon.isNotEmpty)
          ..._buildPeriodTimeline(
            context: context,
            icon: LucideIcons.sun,
            title: 'Buổi trưa (11:30 – 14:00)',
            items: noon,
            logsMap: logsMap,
            selectedDate: selectedDate,
            profile: profile,
            medById: medById,
            settings: settings,
          ),
        if (afternoon.isNotEmpty)
          ..._buildPeriodTimeline(
            context: context,
            icon: LucideIcons.sunset,
            title: 'Buổi chiều (14:00 – 18:00)',
            items: afternoon,
            logsMap: logsMap,
            selectedDate: selectedDate,
            profile: profile,
            medById: medById,
            settings: settings,
          ),
        if (evening.isNotEmpty)
          ..._buildPeriodTimeline(
            context: context,
            icon: LucideIcons.moon,
            title: 'Buổi tối (18:00 – 05:00)',
            items: evening,
            logsMap: logsMap,
            selectedDate: selectedDate,
            profile: profile,
            medById: medById,
            settings: settings,
          ),
      ],
    ];
  }

  List<Widget> _buildSeniorBody({
    required BuildContext context,
    required DateTime now,
    required DateTime selectedDate,
    required List<Reminder> allDayReminders,
    required Map<int, CompletionStatus> logsMap,
    required Map<int, MedicationItem> medById,
    required List<MedicationItem> medications,
    required UserSettings settings,
    required BentoPalette palette,
  }) {
    final controller = ref.read(reminderControllerProvider.notifier);
    final nowMins = now.hour * 60 + now.minute;

    // Ưu tiên tìm thuốc hoặc bữa ăn chưa hoàn thành sắp tới gần nhất
    Reminder? heroReminder;
    for (final r in allDayReminders) {
      if (!r.enabled) continue;
      final isDone = r.id != null && logsMap[r.id] == CompletionStatus.done;
      if (isDone) continue;
      final rMins = r.hour * 60 + r.minute;
      if (rMins >= nowMins - 30) {
        heroReminder = r;
        break;
      }
    }
    heroReminder ??= allDayReminders.cast<Reminder?>().firstWhere(
          (r) =>
              r != null &&
              r.enabled &&
              (r.id == null || logsMap[r.id] != CompletionStatus.done),
          orElse: () => null,
        );

    return [
      if (settings.caregiverNote != null &&
          settings.caregiverNote!.trim().isNotEmpty) ...[
        _CaregiverNoteBento(
          note: settings.caregiverNote!.trim(),
          palette: palette,
        ),
        const SizedBox(height: 12),
      ],
      if (heroReminder != null)
        _SeniorNextHeroCard(
          reminder: heroReminder,
          linkedMedication: heroReminder.medicationId != null
              ? medById[heroReminder.medicationId]
              : null,
          palette: palette,
          onDone: () {
            final id = heroReminder!.id;
            if (id != null) {
              controller.markStatusForDate(
                id,
                CompletionStatus.done,
                selectedDate,
              );
            }
          },
          onSnooze15m: heroReminder.category == ReminderCategory.medication
              ? () => _snoozeMedication5m(heroReminder!)
              : () => _snooze15m(heroReminder!),
        )
      else
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: palette.accentSageSoft,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: palette.accentSage, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(
                LucideIcons.circleCheck,
                size: 36,
                color: palette.accentSage,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Hôm nay cô/chú đã hoàn thành tất cả lịch uống thuốc và sinh hoạt!',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 16),
      SizedBox(
        height: 58,
        width: double.infinity,
        child: FilledButton.tonalIcon(
          onPressed: () => _copyCaregiverReport(
            date: selectedDate,
            dayReminders: allDayReminders,
            logs: logsMap,
            meds: medications,
          ),
          icon: const Icon(LucideIcons.share2, size: 22),
          label: const Text('Gửi báo cáo cho con cháu'),
        ),
      ),
      const SizedBox(height: 18),
      Text(
        'Lịch trong ngày (${allDayReminders.length})',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 10),
      ...allDayReminders.map((reminder) {
        final id = reminder.id;
        return ReminderCard(
          reminder: reminder,
          status: id == null ? null : logsMap[id],
          persona: ExperiencePersona.seniorEasy,
          linkedMedication: reminder.medicationId != null
              ? medById[reminder.medicationId]
              : null,
          onMarkDone: () {
            if (id != null) {
              controller.markStatusForDate(
                id,
                CompletionStatus.done,
                selectedDate,
              );
            }
          },
          onMarkSkipped: () {
            if (id != null) {
              controller.markStatusForDate(
                id,
                CompletionStatus.skipped,
                selectedDate,
              );
            }
          },
          onSnooze15m: () => _snooze15m(reminder),
          onSnoozeMedication5m: reminder.category == ReminderCategory.medication
              ? () => _snoozeMedication5m(reminder)
              : null,
          onToggleEnabled: () => controller.toggleEnabled(reminder),
          onEdit: () => context.push('/reminder/edit', extra: reminder),
        );
      }),
    ];
  }

  List<Widget> _buildKidsBody({
    required BuildContext context,
    required ReminderState state,
    required DateTime selectedDate,
    required List<Reminder> dayReminders,
    required Map<int, CompletionStatus> logsMap,
    required Map<int, MedicationItem> medById,
    required UserSettings settings,
    required BentoPalette palette,
    required BodyProfile profile,
  }) {
    final controller = ref.read(reminderControllerProvider.notifier);
    final enabledCount = dayReminders.where((r) => r.enabled).length;
    final starsEarned = dayReminders
        .where(
          (r) =>
              r.enabled &&
              r.id != null &&
              logsMap[r.id] == CompletionStatus.done,
        )
        .length;

    final praise = starsEarned == 0
        ? 'Bắt đầu nhiệm vụ đầu tiên để nhận Ngôi sao ⭐ nào bé ơi!'
        : starsEarned >= enabledCount && enabledCount > 0
            ? 'Xuất sắc! Bé đã thu thập trọn bộ sao hôm nay 🌟'
            : 'Tuyệt vời! Bé đã giành được $starsEarned Ngôi sao ⭐ — cố lên nhé!';

    return [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.bentoGoals,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.cardBorder, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.star, size: 32, color: palette.accentButter),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Bảng Nhiệm Vụ Siêu Nhí',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceCard,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '⭐ $starsEarned / $enabledCount',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(praise, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
      const SizedBox(height: 16),
      ...dayReminders.map((reminder) {
        final id = reminder.id;
        final linkedMed = reminder.medicationId != null
            ? medById[reminder.medicationId]
            : null;
        return ReminderCard(
          reminder: reminder,
          status: id == null ? null : logsMap[id],
          persona: ExperiencePersona.kidsFun,
          linkedMedication: linkedMed,
          onMarkDone: () async {
            if (id == null) return;
            final needsPin = linkedMed?.requiresAdultConfirm == true;
            final ok = await _verifyParentPinIfRequired(
              settings,
              forceIfKids: needsPin,
              reason:
                  'Thuốc "${reminder.title}" cần phụ huynh nhập mã PIN xác nhận khi bé uống.',
            );
            if (!ok) return;
            await controller.markStatusForDate(
              id,
              CompletionStatus.done,
              selectedDate,
            );
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tuyệt vời! Bé được +1 Ngôi sao ⭐'),
                ),
              );
            }
          },
          onMarkSkipped: () async {
            if (id == null) return;
            await controller.markStatusForDate(
              id,
              CompletionStatus.skipped,
              selectedDate,
            );
          },
          onSnoozeMedication5m: reminder.category == ReminderCategory.medication
              ? () => _snoozeMedication5m(reminder)
              : null,
          onToggleEnabled: () async {
            final ok = await _verifyParentPinIfRequired(
              settings,
              forceIfKids: true,
              reason: 'Nhập mã PIN phụ huynh để bật/tắt lịch của bé.',
            );
            if (ok) {
              await controller.toggleEnabled(reminder);
            }
          },
          onEdit: () async {
            final ok = await _verifyParentPinIfRequired(
              settings,
              forceIfKids: true,
              reason: 'Nhập mã PIN phụ huynh để chỉnh sửa lịch của bé.',
            );
            if (ok && context.mounted) {
              await context.push('/reminder/edit', extra: reminder);
            }
          },
        );
      }),
    ];
  }

  List<Widget> _buildPeriodTimeline({
    required BuildContext context,
    required IconData icon,
    required String title,
    required List<Reminder> items,
    required Map<int, CompletionStatus> logsMap,
    required DateTime selectedDate,
    required BodyProfile profile,
    required Map<int, MedicationItem> medById,
    required UserSettings settings,
  }) {
    final controller = ref.read(reminderControllerProvider.notifier);
    final theme = Theme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);

    return [
      _SectionHeader(
        icon: icon,
        title: title,
        count: items.length,
      ),
      const SizedBox(height: 10),
      ...items.asMap().entries.map((entry) {
        final index = entry.key;
        final reminder = entry.value;
        final id = reminder.id;
        final visual = CategoryStyle.of(
          reminder.category,
          theme.brightness,
          highContrast: highContrast,
        );
        final isLast = index == items.length - 1;

        final card = ReminderCard(
          reminder: reminder,
          status: id == null ? null : logsMap[id],
          persona: settings.personaMode,
          linkedMedication: reminder.medicationId != null
              ? medById[reminder.medicationId]
              : null,
          onMarkDone: () {
            if (id != null) {
              controller.markStatusForDate(
                id,
                CompletionStatus.done,
                selectedDate,
              );
            }
          },
          onMarkSkipped: () {
            if (id != null) {
              controller.markStatusForDate(
                id,
                CompletionStatus.skipped,
                selectedDate,
              );
            }
          },
          onSnoozeMedication5m: reminder.category == ReminderCategory.medication
              ? () => _snoozeMedication5m(reminder)
              : null,
          onToggleEnabled: () async {
            final messenger = ScaffoldMessenger.of(context);
            await controller.toggleEnabled(reminder);
            final count = ref
                    .read(reminderControllerProvider)
                    .value
                    ?.allReminders
                    .where((r) => r.enabled)
                    .length ??
                0;
            messenger.showSnackBar(
              SnackBar(
                content: Text('Đã lên lịch hẹn giờ cho $count lời nhắc nhở!'),
              ),
            );
          },
          onEdit: () => context.push('/reminder/edit', extra: reminder),
          onSwapMeal: reminder.category == ReminderCategory.meal
              ? () {
                  final key = id ?? reminder.hashCode;
                  final nextIdx = (_mealVariantCounters[key] ?? 0) + 1;
                  _mealVariantCounters[key] = nextIdx;
                  controller.swapMealReminderVariant(
                    reminder: reminder,
                    profile: profile,
                    nextVariantIndex: nextIdx,
                  );
                }
              : null,
        );

        final row = IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 22,
                child: Column(
                  children: [
                    const SizedBox(height: 18),
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: visual.foregroundColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: visual.containerColor,
                          width: 2.5,
                        ),
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Expanded(child: card),
            ],
          ),
        );

        if (MediaQuery.disableAnimationsOf(context)) {
          return row;
        }
        return row
            .animate(delay: Duration(milliseconds: (index * 25).clamp(0, 150)))
            .fadeIn(duration: 180.ms)
            .slideY(begin: 0.03, end: 0, duration: 180.ms);
      }),
      const SizedBox(height: 8),
    ];
  }

  void _showScheduledQueueSheet(
    BuildContext context,
    List<Reminder> todayReminders,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) {
        final enabledItems = todayReminders.where((r) => r.enabled).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          shrinkWrap: true,
          children: [
            Text(
              'Hàng đợi thông báo hôm nay (${enabledItems.length})',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Các mốc giờ bên dưới đang được hẹn chuông trong hệ thống.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (enabledItems.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Chưa có lịch nhắc nào đang bật hôm nay.'),
              )
            else
              for (final r in enabledItems)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    LucideIcons.bellRing,
                    color: Theme.of(ctx).colorScheme.primary,
                  ),
                  title: Text(r.title),
                  subtitle: Text(
                    r.repeat == RepeatType.interval
                        ? 'Chu kỳ ${r.intervalMinutes ?? 90}p (${TimeUtils.format24h(r.hour, r.minute)}–${TimeUtils.format24h(r.endHour ?? r.hour, r.endMinute ?? r.minute)})'
                        : 'Hẹn lúc ${TimeUtils.format24h(r.hour, r.minute)}',
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _PersonaQuickSwitcher extends StatelessWidget {
  const _PersonaQuickSwitcher({
    required this.current,
    required this.palette,
    required this.onSelect,
  });

  final ExperiencePersona current;
  final BentoPalette palette;
  final ValueChanged<ExperiencePersona> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          avatar: const Icon(LucideIcons.layoutGrid, size: 15),
          label: const Text('Tiêu chuẩn'),
          selected: current == ExperiencePersona.standard,
          onSelected: (_) => onSelect(ExperiencePersona.standard),
        ),
        ChoiceChip(
          avatar: const Icon(LucideIcons.heartHandshake, size: 15),
          label: const Text('Lớn tuổi'),
          selected: current == ExperiencePersona.seniorEasy,
          onSelected: (_) => onSelect(ExperiencePersona.seniorEasy),
        ),
        ChoiceChip(
          avatar: const Icon(LucideIcons.sparkles, size: 15),
          label: const Text('Trẻ em'),
          selected: current == ExperiencePersona.kidsFun,
          onSelected: (_) => onSelect(ExperiencePersona.kidsFun),
        ),
      ],
    );
  }
}

class _CalendarBentoBlock extends StatelessWidget {
  const _CalendarBentoBlock({
    required this.today,
    required this.selectedDate,
    required this.expanded,
    required this.palette,
    required this.onToggleExpanded,
    required this.onSelect,
  });

  final DateTime today;
  final DateTime selectedDate;
  final bool expanded;
  final BentoPalette palette;
  final VoidCallback onToggleExpanded;
  final ValueChanged<DateTime> onSelect;

  static String _weekdayShort(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'T2';
      case DateTime.tuesday:
        return 'T3';
      case DateTime.wednesday:
        return 'T4';
      case DateTime.thursday:
        return 'T5';
      case DateTime.friday:
        return 'T6';
      case DateTime.saturday:
        return 'T7';
      case DateTime.sunday:
        return 'CN';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = List.generate(
      7,
      (i) => today.subtract(const Duration(days: 1)).add(Duration(days: i)),
    );

    final firstOfMonth = DateTime(selectedDate.year, selectedDate.month, 1);
    final daysInMonth =
        DateTime(selectedDate.year, selectedDate.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.bentoCalendar,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tháng ${selectedDate.month}/${selectedDate.year}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.inkPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onToggleExpanded,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: palette.inkPrimary,
                ),
                icon: Icon(
                  expanded ? LucideIcons.chevronUp : LucideIcons.calendarDays,
                  size: 16,
                ),
                label: Text(expanded ? 'Thu gọn' : 'Lịch tháng'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (!expanded)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: days.map((d) {
                  final isSelected = d.year == selectedDate.year &&
                      d.month == selectedDate.month &&
                      d.day == selectedDate.day;
                  final isToday = d.year == today.year &&
                      d.month == today.month &&
                      d.day == today.day;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => onSelect(d),
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 52,
                          minHeight: 56,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? palette.inkPrimary
                              : palette.surfaceCard.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isToday && !isSelected
                                ? palette.accentCoral
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _weekdayShort(d.weekday),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? palette.surfaceCard
                                    : palette.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${d.day}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? palette.surfaceCard
                                    : palette.inkPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: leadingBlanks + daysInMonth,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.1,
              ),
              itemBuilder: (context, index) {
                if (index < leadingBlanks) return const SizedBox.shrink();
                final dayNum = index - leadingBlanks + 1;
                final d =
                    DateTime(selectedDate.year, selectedDate.month, dayNum);
                final isSelected = d.year == selectedDate.year &&
                    d.month == selectedDate.month &&
                    d.day == selectedDate.day;
                final isToday = d.year == today.year &&
                    d.month == today.month &&
                    d.day == today.day;

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(d),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? palette.inkPrimary
                          : palette.surfaceCard.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(12),
                      border: isToday && !isSelected
                          ? Border.all(color: palette.accentCoral, width: 1.5)
                          : null,
                    ),
                    child: Text(
                      '$dayNum',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: isSelected
                            ? palette.surfaceCard
                            : palette.inkPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SeniorNextHeroCard extends StatelessWidget {
  const _SeniorNextHeroCard({
    required this.reminder,
    required this.linkedMedication,
    required this.palette,
    required this.onDone,
    required this.onSnooze15m,
  });

  final Reminder reminder;
  final MedicationItem? linkedMedication;
  final BentoPalette palette;
  final VoidCallback onDone;
  final VoidCallback onSnooze15m;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMed = reminder.category == ReminderCategory.medication;
    final mealBadge = reminder.mealTiming != null
        ? MedicationMealTiming.fromString(reminder.mealTiming).shortBadge
        : linkedMedication?.mealTiming.shortBadge;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isMed ? palette.accentCoralSoft : palette.bentoTodo,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isMed ? palette.accentCoral : palette.cardBorder,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SẮP TỚI NGAY BÂY GIỜ',
            style: theme.textTheme.labelLarge?.copyWith(
              color: isMed ? palette.accentCoral : palette.inkSecondary,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (linkedMedication != null)
                PillVisualBadge(
                  form: linkedMedication!.form,
                  pillColor: linkedMedication!.pillColor,
                  size: 62,
                )
              else
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: palette.surfaceCard,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    isMed ? LucideIcons.pill : LucideIcons.utensils,
                    size: 32,
                    color: palette.accentCoral,
                  ),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TimeUtils.format24h(reminder.hour, reminder.minute),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      reminder.title,
                      style: theme.textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (mealBadge != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: palette.surfaceCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                mealBadge,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: palette.accentCoral,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onDone,
              style: FilledButton.styleFrom(
                backgroundColor:
                    isMed ? palette.accentCoral : palette.accentSage,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(LucideIcons.circleCheck, size: 24),
              label: Text(isMed ? 'ĐÃ UỐNG / ĐÃ XONG' : 'ĐÃ XONG'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onSnooze15m,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: palette.inkPrimary, width: 1.5),
              ),
              icon: const Icon(LucideIcons.alarmClockPlus, size: 22),
              label: Text(isMed ? 'Uống sau (5p)' : 'NHẮC LẠI 15 PHÚT'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CaregiverNoteBento extends StatelessWidget {
  const _CaregiverNoteBento({
    required this.note,
    required this.palette,
  });

  final String note;
  final BentoPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.bentoNotes,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.stickyNote, size: 20, color: palette.accentButter),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ghi chú dặn dò',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 2),
                Text(note, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationStatusBanner extends StatelessWidget {
  const _NotificationStatusBanner({
    required this.now,
    required this.todayReminders,
    required this.pendingCount,
    required this.palette,
    required this.onTapDetails,
    required this.onTestNotification,
  });

  final DateTime now;
  final List<Reminder> todayReminders;
  final int pendingCount;
  final BentoPalette palette;
  final VoidCallback onTapDetails;
  final VoidCallback onTestNotification;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nowMinutes = now.hour * 60 + now.minute;

    Reminder? nextReminder;
    int? diffMinutes;
    for (final r in todayReminders) {
      if (!r.enabled) continue;
      final rMinutes = r.hour * 60 + r.minute;
      if (rMinutes >= nowMinutes) {
        nextReminder = r;
        diffMinutes = rMinutes - nowMinutes;
        break;
      }
    }

    String nextLabel;
    if (nextReminder != null && diffMinutes != null) {
      final countdown = diffMinutes >= 60
          ? 'còn ${diffMinutes ~/ 60} giờ ${diffMinutes % 60} phút'
          : (diffMinutes == 0 ? 'sắp reo ngay' : 'còn $diffMinutes phút');
      nextLabel =
          'Sắp nhắc: ${TimeUtils.format24h(nextReminder.hour, nextReminder.minute)} – ${nextReminder.title} ($countdown)';
    } else {
      nextLabel = 'Đã qua các mốc chính hôm nay · Hẹn tiếp vào ngày mai';
    }

    return Card(
      elevation: 0,
      color: palette.bentoTodo,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTapDetails,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.bellRing,
                        size: 20,
                        color: palette.accentSage,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Trạng thái Nhắc nhở · $pendingCount chuông đã đặt',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  FilledButton.tonalIcon(
                    onPressed: onTestNotification,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(LucideIcons.volume2, size: 16),
                    label: const Text('Thử chuông báo'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                nextLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.inkPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBentoCard extends StatelessWidget {
  const _ProgressBentoCard({
    required this.state,
    required this.palette,
  });

  final ReminderState state;
  final BentoPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = (state.todayProgress * 100).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.bentoGoals,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            height: 70,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    startDegreeOffset: -90,
                    sectionsSpace: 0,
                    centerSpaceRadius: 24,
                    sections: [
                      PieChartSectionData(
                        value: state.todayProgress > 0
                            ? state.todayProgress * 100
                            : 0.01,
                        color: palette.accentSage,
                        radius: 9,
                        showTitle: false,
                      ),
                      PieChartSectionData(
                        value: ((1 - state.todayProgress) * 100)
                            .clamp(0.01, 100),
                        color: palette.cardBorder,
                        radius: 9,
                        showTitle: false,
                      ),
                    ],
                  ),
                ),
                Text(
                  '$percent%',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tiến độ hôm nay: ${state.todayDoneCount}/${state.todayTotalEnabled}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Chip(
                  avatar: Icon(
                    LucideIcons.flame,
                    size: 16,
                    color: palette.accentCoral,
                  ),
                  label: Text('Chuỗi ${state.currentStreak} ngày'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyHabitsBentoCard extends StatelessWidget {
  const _DailyHabitsBentoCard({
    required this.medsDone,
    required this.medsTotal,
    required this.waterMl,
    required this.waterTargetMl,
    required this.bedtimeStr,
    required this.palette,
    required this.onAddWater,
    required this.onOpenMeds,
  });

  final int medsDone;
  final int medsTotal;
  final int waterMl;
  final int waterTargetMl;
  final String bedtimeStr;
  final BentoPalette palette;
  final VoidCallback onAddWater;
  final VoidCallback onOpenMeds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final waterProgress =
        waterTargetMl > 0 ? (waterMl / waterTargetMl).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.bentoHabits,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.droplets, color: palette.accentBlue),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nước: $waterMl / $waterTargetMl ml',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 140,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: waterProgress,
                            minHeight: 7,
                            color: palette.accentBlue,
                            backgroundColor:
                                palette.surfaceCard.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                onPressed: onAddWater,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: palette.surfaceCard,
                  foregroundColor: palette.inkPrimary,
                ),
                icon: const Icon(LucideIcons.plus, size: 16),
                label: const Text('+200ml'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: Icon(
                  LucideIcons.pill,
                  size: 16,
                  color: palette.accentCoral,
                ),
                backgroundColor: palette.surfaceCard,
                label: Text('Thuốc: $medsDone/$medsTotal'),
                onPressed: onOpenMeds,
              ),
              Chip(
                avatar: Icon(
                  LucideIcons.moon,
                  size: 16,
                  color: palette.accentIndigo,
                ),
                backgroundColor: palette.surfaceCard,
                label: Text('Ngủ: $bedtimeStr'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.count,
  });

  final IconData icon;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$title ($count)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionEmptyHint extends StatelessWidget {
  const _SectionEmptyHint({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(message),
      ),
    );
  }
}

class _EmptyOnboardingView extends StatelessWidget {
  const _EmptyOnboardingView({
    required this.onSelectPreset,
    required this.onOpenSmartPlanner,
    required this.onCreateManual,
  });

  final Future<void> Function(PresetId presetId) onSelectPreset;
  final VoidCallback onOpenSmartPlanner;
  final VoidCallback onCreateManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final presets = WorkMealGuide.getAllPresets();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Text(
              'Chào mừng bạn đến với Nhắc Nhở',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Bạn có thể nhờ Trợ lý Lập lịch tự xếp việc theo giờ thức thực tế, hoặc chọn nhanh 1 trong 9 Bộ lịch mẫu theo độ tuổi bên dưới:',
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: onOpenSmartPlanner,
                icon: const Icon(LucideIcons.sparkles),
                label: const Text('Mở Trợ lý Lập lịch thông minh'),
              ),
            ),
            const SizedBox(height: 16),
            ...presets.map(
              (preset) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        preset.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(preset.description),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.tonal(
                          onPressed: () => onSelectPreset(preset.id),
                          child: Text('Áp dụng mẫu ${preset.name}'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: onCreateManual,
                icon: const Icon(LucideIcons.plus),
                label: const Text('Tự tạo nhắc nhở đầu tiên'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MinimalEmptyRemindersView extends StatelessWidget {
  const _MinimalEmptyRemindersView({
    required this.palette,
    required this.onOpenSmartPlanner,
    required this.onCreateManual,
  });

  final BentoPalette palette;
  final VoidCallback onOpenSmartPlanner;
  final VoidCallback onCreateManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 108),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: palette.bentoTodo,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: palette.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    LucideIcons.calendarCheck,
                    size: 40,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Chưa có lịch nhắc nào hôm nay',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: palette.inkPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dùng Trợ lý Lập lịch thông minh để tự xếp việc theo nhịp sinh học, hoặc tự thêm từng lời nhắc theo ý bạn.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.inkSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: FilledButton.icon(
                      onPressed: onOpenSmartPlanner,
                      icon: const Icon(LucideIcons.sparkles),
                      label: const Text('Lập lịch thông minh'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: OutlinedButton.icon(
                      onPressed: onCreateManual,
                      icon: const Icon(LucideIcons.plus),
                      label: const Text('Thêm nhắc thủ công'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
