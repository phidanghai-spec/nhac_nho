// Modal thêm/chỉnh sửa thuốc trong Tủ thuốc với xem trước giờ neo theo bữa ăn/giấc ngủ.

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../core/time_utils.dart';
import '../../domain/entities/medication_item.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/logic/medication_planner.dart';
import '../theme/app_theme.dart';
import 'pill_visual_badge.dart';

class MedicationFormSheet extends ConsumerStatefulWidget {
  const MedicationFormSheet({
    super.key,
    this.initialItem,
  });

  final MedicationItem? initialItem;

  static Future<void> show(
    BuildContext context, {
    MedicationItem? initialItem,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => MedicationFormSheet(initialItem: initialItem),
    );
  }

  @override
  ConsumerState<MedicationFormSheet> createState() =>
      _MedicationFormSheetState();
}

class _MedicationFormSheetState extends ConsumerState<MedicationFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _stockController;
  late final TextEditingController _noteController;

  late MedicationForm _form;
  late PillColor _pillColor;
  late MedicationMealTiming _mealTiming;
  late Set<int> _selectedMealSlots; // 0 = Sáng, 1 = Trưa, 2 = Tối
  late TimeOfDay _fixedTime;
  late bool _requiresAdultConfirm;
  bool _saving = false;

  static const List<String> _quickDosages = [
    '1/2 viên',
    '1 viên',
    '2 viên',
    '5 ml',
    '1 gói',
  ];

  bool get _isEditing => widget.initialItem != null;

  bool get _usesMealSlot =>
      _mealTiming == MedicationMealTiming.beforeMeal30m ||
      _mealTiming == MedicationMealTiming.withMeal ||
      _mealTiming == MedicationMealTiming.afterMeal30m;

  int get _mealSlotsMask {
    var mask = 0;
    if (_selectedMealSlots.contains(0)) mask |= 1;
    if (_selectedMealSlots.contains(1)) mask |= 2;
    if (_selectedMealSlots.contains(2)) mask |= 4;
    return mask == 0 ? 1 : mask;
  }

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _nameController = TextEditingController(text: item?.name ?? '');
    _dosageController = TextEditingController(
      text: item?.dosageText ?? '1 viên',
    );
    _stockController = TextEditingController(
      text: item?.remainingDoses?.toString() ?? '30',
    );
    _noteController = TextEditingController(text: item?.doctorNote ?? '');
    _form = item?.form ?? MedicationForm.tablet;
    _pillColor = item?.pillColor ?? PillColor.coral;
    _mealTiming = item?.mealTiming ?? MedicationMealTiming.afterMeal30m;
    _selectedMealSlots =
        item == null ? {0} : item.activeSlotIndices.toSet();
    _fixedTime = TimeOfDay(
      hour: item?.hour ?? 8,
      minute: item?.minute ?? 0,
    );
    _requiresAdultConfirm = item?.requiresAdultConfirm ?? false;
  }

  void _toggleMealSlot(int slot, bool selected) {
    setState(() {
      if (selected) {
        _selectedMealSlots.add(slot);
      } else if (_selectedMealSlots.length > 1) {
        _selectedMealSlots.remove(slot);
      }
    });
  }

  MedicationItem _buildPreviewItem() {
    return MedicationItem(
      id: widget.initialItem?.id,
      name: _nameController.text.trim(),
      dosageText: _dosageController.text.trim(),
      form: _form,
      pillColor: _pillColor,
      mealTiming: _mealTiming,
      hour: _fixedTime.hour,
      minute: _fixedTime.minute,
      mealSlotsMask: _mealSlotsMask,
      createdAt: widget.initialItem?.createdAt ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _stockController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickFixedTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _fixedTime,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked != null) {
      setState(() => _fixedTime = picked);
    }
  }

  Future<void> _save(UserSettings settings) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    try {
      final previewTimes = MedicationPlanner.computeAllAnchoredTimes(
        _buildPreviewItem(),
        settings,
      );
      final firstTime = previewTimes.first;
      final timesText = previewTimes.map((t) => t.format24h()).join(' · ');
      final stockText = _stockController.text.trim();
      final remaining = stockText.isEmpty ? null : int.tryParse(stockText);
      final noteText = _noteController.text.trim();

      final item = MedicationItem(
        id: widget.initialItem?.id,
        name: _nameController.text.trim(),
        dosageText: _dosageController.text.trim(),
        form: _form,
        pillColor: _pillColor,
        mealTiming: _mealTiming,
        hour: firstTime.hour,
        minute: firstTime.minute,
        mealSlotsMask: _mealSlotsMask,
        remainingDoses: remaining,
        lowStockThreshold: widget.initialItem?.lowStockThreshold ?? 5,
        doctorNote: noteText.isEmpty ? null : noteText,
        requiresAdultConfirm: _requiresAdultConfirm,
        enabled: widget.initialItem?.enabled ?? true,
        createdAt:
            widget.initialItem?.createdAt ?? DateTime.now().toIso8601String(),
      );

      final notifier = ref.read(medicationListProvider.notifier);
      if (_isEditing) {
        await notifier.updateMedication(item);
      } else {
        await notifier.addMedication(item);
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Đã cập nhật thuốc "${item.name}" ($timesText)'
                  : 'Đã thêm "${item.name}" và hẹn nhắc lúc $timesText',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();
    final palette = BentoPalette.of(context, persona: settings.personaMode);
    final previewTimes = MedicationPlanner.computeAllAnchoredTimes(
      _buildPreviewItem(),
      settings,
    );
    final previewText = previewTimes.map((t) => t.format24h()).join(' · ');

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PillVisualBadge(
                    form: _form,
                    pillColor: _pillColor,
                    size: 48,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing
                              ? 'Chỉnh sửa thuốc'
                              : 'Thêm thuốc / Vitamin',
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          'Tự động đồng bộ lịch nhắc ưu tiên cao nhất',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Tên thuốc / Thực phẩm bổ sung *',
                  hintText: 'VD: Huyết áp Amlodipin, Vitamin D3, Omega-3',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Vui lòng nhập tên thuốc.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _dosageController,
                decoration: const InputDecoration(
                  labelText: 'Liều dùng *',
                  hintText: 'VD: 1 viên, 5ml, 1 gói',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Vui lòng nhập liều dùng.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickDosages.map((dose) {
                  return ChoiceChip(
                    label: Text(dose),
                    selected: _dosageController.text.trim() == dose,
                    onSelected: (_) {
                      setState(() {
                        _dosageController.text = dose;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text('Dạng thuốc', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MedicationForm.values.map((f) {
                  return ChoiceChip(
                    avatar: PillVisualBadge(
                      form: f,
                      pillColor: _pillColor,
                      size: 22,
                    ),
                    label: Text(f.displayName),
                    selected: _form == f,
                    onSelected: (_) => setState(() => _form = f),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text('Màu nhận diện viên thuốc', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: PillColor.values.map((c) {
                  final selected = _pillColor == c;
                  final swatchColor = Color(c.colorValue);
                  return Semantics(
                    label: c.label,
                    selected: selected,
                    button: true,
                    child: InkWell(
                      onTap: () => setState(() => _pillColor = c),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: swatchColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? theme.colorScheme.primary
                                : palette.inkSecondary.withValues(alpha: 0.45),
                            width: selected ? 3 : 1.5,
                          ),
                        ),
                        child: selected
                            ? Icon(
                                LucideIcons.check,
                                size: 22,
                                color: c == PillColor.white
                                    ? const Color(0xFF2D2342)
                                    : Colors.white,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                'Thời điểm uống (neo theo bữa ăn / giấc ngủ)',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MedicationMealTiming.values.map((t) {
                  return ChoiceChip(
                    label: Text(t.displayName),
                    selected: _mealTiming == t,
                    onSelected: (_) => setState(() => _mealTiming = t),
                  );
                }).toList(),
              ),
              if (_usesMealSlot) ...[
                const SizedBox(height: 12),
                Text(
                  'Chọn các bữa uống trong ngày (có thể chọn nhiều)',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      label: Text('Sáng (${settings.breakfastTime})'),
                      selected: _selectedMealSlots.contains(0),
                      onSelected: (v) => _toggleMealSlot(0, v),
                    ),
                    FilterChip(
                      label: Text('Trưa (${settings.lunchTime})'),
                      selected: _selectedMealSlots.contains(1),
                      onSelected: (v) => _toggleMealSlot(1, v),
                    ),
                    FilterChip(
                      label: Text('Tối (${settings.dinnerTime})'),
                      selected: _selectedMealSlots.contains(2),
                      onSelected: (v) => _toggleMealSlot(2, v),
                    ),
                  ],
                ),
              ],
              if (_mealTiming == MedicationMealTiming.fixedTime) ...[
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Chọn giờ cố định (24h)'),
                  trailing: FilledButton.tonal(
                    onPressed: _pickFixedTime,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(84, 48),
                    ),
                    child: Text(
                      TimeUtils.format24h(_fixedTime.hour, _fixedTime.minute),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.accentCoralSoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: palette.accentCoral.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.clock, color: palette.accentCoral),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Giờ nhắc dự kiến: $previewText',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: palette.accentCoral,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            _mealTiming.shortBadge,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: palette.inkPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.bentoNotes,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.cardBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      LucideIcons.volume2,
                      size: 20,
                      color: palette.accentCoral,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Chuông giọng nói 'Uống thuốc! Uống thuốc!' tự nhắc lại mỗi 5 phút nếu chưa uống hoặc chọn Uống sau, và dừng hẳn khi bấm Đã uống.",
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.inkPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _stockController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Số liều còn lại trong hộp (tùy chọn)',
                  hintText: 'VD: 30 — app tự trừ mỗi khi bạn đánh dấu Đã uống',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú thuốc gì / Chỉ định bác sĩ',
                  hintText: 'VD: Paracetamol 500mg hạ sốt, uống sau ăn no...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Cần người lớn xác nhận khi uống'),
                subtitle: const Text(
                  'Hữu ích cho trẻ nhỏ: hỏi mã PIN Phụ Huynh trước khi đánh dấu đã uống.',
                ),
                value: _requiresAdultConfirm,
                onChanged: (v) => setState(() => _requiresAdultConfirm = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _saving ? null : () => _save(settings),
                  icon: const Icon(LucideIcons.check),
                  label: Text(
                    _isEditing ? 'Lưu thay đổi thuốc' : 'Lưu vào Tủ thuốc',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
