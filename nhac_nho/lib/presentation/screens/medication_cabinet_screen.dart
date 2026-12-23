// Màn hình Tủ thuốc cá nhân: quản lý viên thuốc theo hình/màu, tồn kho, nạp thêm +10 liều & miễn trừ y tế.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../core/constants.dart';
import '../../domain/entities/medication_item.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/logic/medication_planner.dart';
import '../theme/app_theme.dart';
import '../widgets/medication_form_sheet.dart';
import '../widgets/parent_pin_dialog.dart';
import '../widgets/pill_visual_badge.dart';

class MedicationCabinetScreen extends ConsumerWidget {
  const MedicationCabinetScreen({super.key});

  Future<bool> _guardPinIfNeeded(
    BuildContext context,
    UserSettings settings,
    String reason,
  ) async {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final medsAsync = ref.watch(medicationListProvider);
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();
    final theme = Theme.of(context);
    final palette = BentoPalette.of(context, persona: settings.personaMode);
    final isSenior = settings.personaMode == ExperiencePersona.seniorEasy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tủ thuốc'),
        actions: [
          Semantics(
            label: 'Thêm thuốc mới vào tủ thuốc',
            button: true,
            child: IconButton(
              onPressed: () async {
                final ok = await _guardPinIfNeeded(
                  context,
                  settings,
                  'Nhập mã PIN phụ huynh để thêm thuốc mới.',
                );
                if (ok && context.mounted) {
                  await MedicationFormSheet.show(context);
                }
              },
              icon: const Icon(LucideIcons.plus),
              tooltip: 'Thêm thuốc',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final ok = await _guardPinIfNeeded(
            context,
            settings,
            'Nhập mã PIN phụ huynh để thêm thuốc mới.',
          );
          if (ok && context.mounted) {
            await MedicationFormSheet.show(context);
          }
        },
        icon: const Icon(LucideIcons.pill),
        label: const Text('Thêm thuốc'),
      ),
      body: medsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Không tải được tủ thuốc: $err'),
          ),
        ),
        data: (meds) {
          final lowStockCount = meds.where((m) => m.isLowStock).length;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
                children: [
                  _CabinetSummaryBento(
                    totalMeds: meds.length,
                    lowStockCount: lowStockCount,
                    palette: palette,
                    isSenior: isSenior,
                    onTestMedicationVoice: () async {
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
                            'Đang phát giọng nhắc "Uống thuốc! Uống thuốc!" (bấm Đã uống xong hoặc Uống sau 5p trên thông báo).',
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  if (lowStockCount > 0) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.accentCoralSoft,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: palette.accentCoral,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            LucideIcons.triangleAlert,
                            color: palette.accentCoral,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sắp hết thuốc',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: palette.accentCoral,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Có $lowStockCount loại thuốc sắp hết liều. Hãy bấm "+10 liều" sau khi mua bổ sung.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: palette.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (meds.isEmpty)
                    Card(
                      color: palette.bentoTodo,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.pill,
                                  size: 28,
                                  color: palette.accentCoral,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Tủ thuốc đang trống',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Thêm thuốc uống hàng ngày, vitamin hoặc thuốc theo đơn bác sĩ. '
                              'Ứng dụng tự động neo giờ theo bữa ăn, ưu tiên nhắc sớm nhất và báo khi sắp hết thuốc.',
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: isSenior ? 56 : 48,
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () =>
                                    MedicationFormSheet.show(context),
                                icon: const Icon(LucideIcons.plus),
                                label: const Text('Thêm loại thuốc đầu tiên'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...meds.map(
                      (item) => _MedicationBentoCard(
                        item: item,
                        settings: settings,
                        palette: palette,
                        isSenior: isSenior,
                        onRefill: () async {
                          if (item.id == null) return;
                          await ref
                              .read(medicationListProvider.notifier)
                              .refillStock(item.id!, 10);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Đã nạp thêm +10 liều cho ${item.name}.',
                                ),
                              ),
                            );
                          }
                        },
                        onEdit: () async {
                          final ok = await _guardPinIfNeeded(
                            context,
                            settings,
                            'Nhập mã PIN phụ huynh để chỉnh sửa thuốc.',
                          );
                          if (ok && context.mounted) {
                            await MedicationFormSheet.show(
                              context,
                              initialItem: item,
                            );
                          }
                        },
                        onDelete: () async {
                          if (item.id == null) return;
                          final ok = await _guardPinIfNeeded(
                            context,
                            settings,
                            'Nhập mã PIN phụ huynh để xóa thuốc khỏi tủ.',
                          );
                          if (!ok || !context.mounted) return;
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Xóa thuốc khỏi tủ?'),
                              content: Text(
                                'Bạn có chắc muốn xóa "${item.name}" và lịch nhắc liên kết không?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(false),
                                  child: const Text('Hủy'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  child: const Text('Xóa'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await ref
                                .read(medicationListProvider.notifier)
                                .deleteMedication(item.id!);
                          }
                        },
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (lowStockCount > 0) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.accentCoralSoft,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: palette.accentCoral,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            LucideIcons.triangleAlert,
                            color: palette.accentCoral,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sắp hết thuốc',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: palette.accentCoral,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Có $lowStockCount loại thuốc sắp hết liều. Hãy bấm "+10 liều" sau khi mua bổ sung.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: palette.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.bentoNotes,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          LucideIcons.info,
                          size: 20,
                          color: palette.accentCoral,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            HealthDisclaimer.medicationDisclaimer,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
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

class _CabinetSummaryBento extends StatelessWidget {
  const _CabinetSummaryBento({
    required this.totalMeds,
    required this.lowStockCount,
    required this.palette,
    required this.isSenior,
    required this.onTestMedicationVoice,
  });

  final int totalMeds;
  final int lowStockCount;
  final BentoPalette palette;
  final bool isSenior;
  final VoidCallback onTestMedicationVoice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.bentoCalendar,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: palette.surfaceCard,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  LucideIcons.pill,
                  color: palette.accentCoral,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Đang theo dõi $totalMeds loại thuốc',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      lowStockCount > 0
                          ? '$lowStockCount loại sắp hết liều — nên mua bổ sung'
                          : 'Tồn kho ổn định · Thông báo ưu tiên cao nhất',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: lowStockCount > 0
                            ? palette.accentCoral
                            : palette.inkSecondary,
                        fontWeight: lowStockCount > 0
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: isSenior ? 52 : 48,
            child: FilledButton.tonalIcon(
              onPressed: onTestMedicationVoice,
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
    );
  }
}

class _MedicationBentoCard extends StatelessWidget {
  const _MedicationBentoCard({
    required this.item,
    required this.settings,
    required this.palette,
    required this.isSenior,
    required this.onRefill,
    required this.onEdit,
    required this.onDelete,
  });

  final MedicationItem item;
  final UserSettings settings;
  final BentoPalette palette;
  final bool isSenior;
  final VoidCallback onRefill;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final anchoredTimes = MedicationPlanner.computeAllAnchoredTimes(
      item,
      settings,
    );
    final timesDisplay = anchoredTimes.map((t) => t.format24h()).join(' · ');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PillVisualBadge(
                  form: item.form,
                  pillColor: item.pillColor,
                  size: isSenior ? 56 : 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.dosageText} · ${item.form.displayName}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accentCoralSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    timesDisplay,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: palette.accentCoral,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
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
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: palette.bentoTodo,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: Text(
                    item.mealTiming.shortBadge,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (item.remainingDoses != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: item.isLowStock
                          ? palette.accentCoralSoft
                          : palette.accentSageSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.isLowStock
                              ? LucideIcons.triangleAlert
                              : LucideIcons.packageCheck,
                          size: 15,
                          color: item.isLowStock
                              ? palette.accentCoral
                              : palette.accentSage,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            item.isLowStock
                                ? 'Sắp hết: còn ${item.remainingDoses} liều'
                                : 'Còn ${item.remainingDoses} liều',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: item.isLowStock
                                  ? palette.accentCoral
                                  : palette.inkPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (item.requiresAdultConfirm)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accentIndigoSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Cần phụ huynh xác nhận',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.accentIndigo,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            if (item.doctorNote != null &&
                item.doctorNote!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.bentoNotes,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Dặn dò: ${item.doctorNote}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.inkPrimary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (item.remainingDoses != null)
                  SizedBox(
                    height: isSenior ? 52 : 48,
                    child: FilledButton.tonalIcon(
                      onPressed: onRefill,
                      icon: const Icon(LucideIcons.plus, size: 16),
                      label: const Text('+10 liều'),
                    ),
                  ),
                SizedBox(
                  height: isSenior ? 52 : 48,
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(LucideIcons.pencil, size: 16),
                    label: const Text('Sửa'),
                  ),
                ),
                Semantics(
                  label: 'Xóa thuốc ${item.name}',
                  button: true,
                  child: IconButton(
                    onPressed: onDelete,
                    icon: Icon(
                      LucideIcons.trash2,
                      color: palette.accentCoral,
                    ),
                    tooltip: 'Xóa thuốc',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
