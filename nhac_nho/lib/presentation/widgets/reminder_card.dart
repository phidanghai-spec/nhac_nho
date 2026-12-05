// Widget thẻ nhắc nhở đa lứa tuổi (Tiêu chuẩn, Người lớn tuổi, Trẻ em) hỗ trợ PillVisualBadge & chống overflow.

import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/time_utils.dart';
import '../../domain/entities/completion_log.dart';
import '../../domain/entities/medication_item.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/logic/adaptive_food_catalog.dart';
import '../theme/app_theme.dart';
import '../theme/category_style.dart';
import 'pill_visual_badge.dart';

class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.status,
    required this.onMarkDone,
    required this.onMarkSkipped,
    required this.onToggleEnabled,
    required this.onEdit,
    this.onSwapMeal,
    this.onSnooze15m,
    this.onSnoozeMedication5m,
    this.persona = ExperiencePersona.standard,
    this.linkedMedication,
  });

  final Reminder reminder;
  final CompletionStatus? status;
  final VoidCallback onMarkDone;
  final VoidCallback onMarkSkipped;
  final VoidCallback onToggleEnabled;
  final VoidCallback onEdit;
  final VoidCallback? onSwapMeal;
  final VoidCallback? onSnooze15m;
  final VoidCallback? onSnoozeMedication5m;
  final ExperiencePersona persona;
  final MedicationItem? linkedMedication;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final palette = BentoPalette.of(context, persona: persona);
    final visual = CategoryStyle.of(
      reminder.category,
      theme.brightness,
      highContrast: highContrast || persona == ExperiencePersona.seniorEasy,
    );
    final isDone = status == CompletionStatus.done;
    final isSkipped = status == CompletionStatus.skipped;
    final isSenior = persona == ExperiencePersona.seniorEasy;
    final isKids = persona == ExperiencePersona.kidsFun;
    final isMed = reminder.category == ReminderCategory.medication;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.45;

    final timeLabel = reminder.repeat == RepeatType.interval &&
            reminder.endHour != null &&
            reminder.endMinute != null
        ? '${TimeUtils.format24h(reminder.hour, reminder.minute)}–'
            '${TimeUtils.format24h(reminder.endHour!, reminder.endMinute!)} '
            '(mỗi ${reminder.intervalMinutes ?? 90}p)'
        : TimeUtils.format24h(reminder.hour, reminder.minute);

    final foodItems = AdaptiveFoodCatalog.parseFoodItemsFromNote(reminder.note);
    final advice = AdaptiveFoodCatalog.extractAdviceFromNote(reminder.note);
    final mealTimingBadge = reminder.mealTiming != null
        ? MedicationMealTiming.fromString(reminder.mealTiming).shortBadge
        : linkedMedication?.mealTiming.shortBadge;

    final cardColor = isKids
        ? (isDone ? palette.accentSageSoft : palette.surfaceCard)
        : palette.surfaceCard;

    final cardContent = Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isSenior ? 22 : 20),
        side: BorderSide(
          color: isDone
              ? visual.foregroundColor.withValues(alpha: 0.85)
              : (isMed
                  ? palette.accentCoral.withValues(alpha: 0.5)
                  : palette.cardBorder),
          width: isDone || isSenior ? 1.8 : 1.0,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: isSenior ? 72 : 0),
        child: Opacity(
          opacity: reminder.enabled ? 1.0 : 0.6,
          child: Padding(
            padding: EdgeInsets.all(isSenior ? 16 : 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (linkedMedication != null) ...[
                      PillVisualBadge(
                        form: linkedMedication!.form,
                        pillColor: linkedMedication!.pillColor,
                        size: isSenior ? 52 : 42,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: visual.containerColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  visual.icon,
                                  size: isSenior ? 18 : 15,
                                  color: visual.foregroundColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  visual.label,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: visual.foregroundColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            timeLabel,
                            style: (isSenior
                                    ? theme.textTheme.titleLarge
                                    : theme.textTheme.titleMedium)
                                ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: palette.inkPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (mealTimingBadge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: palette.accentCoralSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                mealTimingBadge,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: palette.accentCoral,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          if (reminder.priority == 1 && !isMed)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.accentCoralSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Quan trọng (MIT)',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: palette.accentCoral,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (linkedMedication?.requiresAdultConfirm == true &&
                              isKids)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.accentIndigoSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.lock,
                                    size: 12,
                                    color: palette.accentIndigo,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Phụ huynh xác nhận',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: palette.accentIndigo,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (!isSenior)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: reminder.enabled
                                    ? palette.bentoTodo
                                    : theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    reminder.enabled
                                        ? LucideIcons.bellRing
                                        : LucideIcons.bellOff,
                                    size: 13,
                                    color: reminder.enabled
                                        ? palette.inkPrimary
                                        : palette.inkSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    reminder.enabled
                                        ? 'Chuông ${TimeUtils.format24h(reminder.hour, reminder.minute)}'
                                        : 'Đã tắt',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: reminder.enabled
                                          ? palette.inkPrimary
                                          : palette.inkSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    Semantics(
                      label: 'Chỉnh sửa nhắc ${reminder.title}',
                      button: true,
                      child: IconButton(
                        onPressed: onEdit,
                        icon: const Icon(LucideIcons.pencil, size: 20),
                        tooltip: 'Chỉnh sửa',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                      ),
                    ),
                    if (!isSenior)
                      Semantics(
                        label: reminder.enabled
                            ? 'Tắt nhắc ${reminder.title}'
                            : 'Bật nhắc ${reminder.title}',
                        toggled: reminder.enabled,
                        child: Switch(
                          value: reminder.enabled,
                          onChanged: (_) => onToggleEnabled(),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        reminder.title,
                        style: (isSenior
                                ? theme.textTheme.titleLarge
                                : theme.textTheme.titleMedium)
                            ?.copyWith(
                          decoration:
                              isDone ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    if (reminder.category == ReminderCategory.meal &&
                        onSwapMeal != null &&
                        !isSenior)
                      TextButton.icon(
                        onPressed: onSwapMeal,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(LucideIcons.refreshCw, size: 16),
                        label: const Text('Đổi món'),
                      ),
                  ],
                ),
                if (foodItems.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: foodItems
                        .map(
                          (item) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: palette.bentoTodo,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              item,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.inkPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (advice.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: palette.bentoNotes,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      advice,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.inkPrimary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _buildActionButtons(
                  context: context,
                  theme: theme,
                  palette: palette,
                  visual: visual,
                  isDone: isDone,
                  isSkipped: isSkipped,
                  isSenior: isSenior,
                  isKids: isKids,
                  isMed: isMed,
                  stackVertically: largeText || isSenior,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (isSenior) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: cardContent,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Slidable(
        key: ValueKey(
          'slidable_${reminder.id ?? reminder.title}_${reminder.hour}_${reminder.minute}',
        ),
        startActionPane: ActionPane(
          motion: const DrawerMotion(),
          extentRatio: 0.28,
          children: [
            SlidableAction(
              onPressed: (_) => onMarkDone(),
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              icon: LucideIcons.check,
              label: isMed ? 'Đã uống' : 'Xong',
              borderRadius: BorderRadius.circular(20),
            ),
          ],
        ),
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          extentRatio: 0.28,
          children: [
            SlidableAction(
              onPressed: (_) => onMarkSkipped(),
              backgroundColor: theme.colorScheme.errorContainer,
              foregroundColor: theme.colorScheme.onErrorContainer,
              icon: LucideIcons.skipForward,
              label: 'Bỏ qua',
              borderRadius: BorderRadius.circular(20),
            ),
          ],
        ),
        child: cardContent,
      ),
    );
  }

  Widget _buildActionButtons({
    required BuildContext context,
    required ThemeData theme,
    required BentoPalette palette,
    required CategoryVisual visual,
    required bool isDone,
    required bool isSkipped,
    required bool isSenior,
    required bool isKids,
    required bool isMed,
    required bool stackVertically,
  }) {
    final btnHeight = isSenior ? 56.0 : 48.0;

    final primaryLabel = isSenior
        ? (isDone
            ? (isMed ? 'ĐÃ UỐNG XONG' : 'ĐÃ HOÀN THÀNH')
            : (isMed ? 'ĐÃ UỐNG THUỐC' : 'ĐÃ XONG'))
        : (isKids
            ? (isDone ? 'Đã xong ⭐' : 'Hoàn thành ⭐')
            : (isDone ? 'Đã xong' : (isMed ? 'Đã uống' : 'Xong')));

    final useMedSnooze = isMed && onSnoozeMedication5m != null;
    final useSeniorSnooze = !useMedSnooze && isSenior && onSnooze15m != null;

    final secondaryButton = SizedBox(
      height: btnHeight,
      width: stackVertically ? double.infinity : null,
      child: OutlinedButton.icon(
        onPressed: useMedSnooze
            ? onSnoozeMedication5m
            : (useSeniorSnooze ? onSnooze15m : onMarkSkipped),
        icon: Icon(
          (useMedSnooze || useSeniorSnooze)
              ? LucideIcons.alarmClockPlus
              : (isSkipped
                  ? LucideIcons.skipForward
                  : LucideIcons.fastForward),
          size: isSenior ? 20 : 18,
        ),
        label: Text(
          useMedSnooze
              ? 'Uống sau (5p)'
              : (useSeniorSnooze
                  ? 'NHẮC LẠI 15 PHÚT'
                  : (isSkipped ? 'Đã bỏ qua' : 'Bỏ qua')),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor:
              isSkipped ? palette.accentCoral : palette.inkPrimary,
          side: BorderSide(
            color: isSkipped ? palette.accentCoral : palette.cardBorder,
            width: isSenior ? 1.5 : 1.0,
          ),
        ),
      ),
    );

    final primaryButton = SizedBox(
      height: btnHeight,
      width: stackVertically ? double.infinity : null,
      child: FilledButton.icon(
        onPressed: onMarkDone,
        icon: Icon(
          isDone ? LucideIcons.circleCheck : LucideIcons.check,
          size: isSenior ? 22 : 18,
        ),
        label: Text(primaryLabel),
        style: FilledButton.styleFrom(
          backgroundColor: isDone
              ? visual.foregroundColor
              : (isMed ? palette.accentCoral : theme.colorScheme.primary),
          foregroundColor: theme.brightness == Brightness.dark
              ? Colors.black
              : Colors.white,
        ),
      ),
    );

    if (stackVertically) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          primaryButton,
          const SizedBox(height: 10),
          secondaryButton,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: secondaryButton),
        const SizedBox(width: 12),
        Expanded(child: primaryButton),
      ],
    );
  }
}
