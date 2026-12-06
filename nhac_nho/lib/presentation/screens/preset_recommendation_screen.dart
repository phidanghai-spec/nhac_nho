// Màn hình gợi ý bộ lịch mẫu cá nhân hóa sau khi hoàn tất 3 bước hồ sơ.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../domain/entities/body_profile.dart';
import '../../domain/entities/preset_profile.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/logic/preset_recommender.dart';
import '../../domain/logic/work_meal_guide.dart';
import '../theme/app_theme.dart';
import 'onboarding_wizard_screen.dart';

class PresetRecommendationScreen extends ConsumerStatefulWidget {
  const PresetRecommendationScreen({
    super.key,
    this.draft,
  });

  final OnboardingDraft? draft;

  @override
  ConsumerState<PresetRecommendationScreen> createState() =>
      _PresetRecommendationScreenState();
}

class _PresetRecommendationScreenState
    extends ConsumerState<PresetRecommendationScreen> {
  PresetId? _applyingPresetId;
  bool _applyingCustom = false;

  OnboardingDraft _resolveDraft() {
    if (widget.draft != null) return widget.draft!;
    final settings =
        ref.read(userSettingsProvider).value ?? const UserSettings();
    final profile = ref.read(bodyProfileProvider).value ?? const BodyProfile();
    final account = ref.read(authControllerProvider).value;
    return OnboardingDraft(
      jobKey: account?.jobTitle ?? settings.selectedPreset,
      userSettings: settings,
      bodyProfile: profile,
    );
  }

  Future<void> _applyCustomSchedule(OnboardingDraft draft) async {
    if (_applyingCustom || _applyingPresetId != null) return;
    setState(() => _applyingCustom = true);
    try {
      await ref
          .read(reminderControllerProvider.notifier)
          .completeOnboardingWithCustomSchedule(
            settings: draft.userSettings,
            profile: draft.bodyProfile,
          );
      await ref.read(authControllerProvider.notifier).completeProfileSetup(
            jobTitle: draft.jobKey,
            personaMode: draft.userSettings.personaMode,
          );
      if (mounted) {
        context.go('/home');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể khởi tạo lịch cá nhân lúc này. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _applyingCustom = false);
      }
    }
  }

  Future<void> _applyPreset(PresetId presetId, OnboardingDraft draft) async {
    if (_applyingCustom || _applyingPresetId != null) return;
    setState(() => _applyingPresetId = presetId);
    try {
      await ref
          .read(reminderControllerProvider.notifier)
          .completeOnboardingWithPreset(
            presetId: presetId,
            settings: draft.userSettings,
            profile: draft.bodyProfile,
          );
      await ref.read(authControllerProvider.notifier).completeProfileSetup(
            jobTitle: draft.jobKey,
            personaMode: draft.userSettings.personaMode,
          );
      if (mounted) {
        context.go('/home');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể áp dụng bộ lịch lúc này. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _applyingPresetId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _resolveDraft();
    final theme = Theme.of(context);
    final palette = BentoPalette.of(
      context,
      persona: draft.userSettings.personaMode,
    );

    final recommendation = PresetRecommender.recommend(
      jobKey: draft.jobKey,
      profile: draft.bodyProfile,
      settings: draft.userSettings,
    );
    final allPresets = WorkMealGuide.getAllPresets();
    final recommendedPreset = allPresets.firstWhere(
      (p) => p.id == recommendation.recommendedPresetId,
      orElse: () => allPresets.first,
    );
    final otherPresets = allPresets
        .where((p) => p.id != recommendation.recommendedPresetId)
        .toList();

    final isBusy = _applyingCustom || _applyingPresetId != null;

    return Scaffold(
      backgroundColor: palette.surfaceBase,
      appBar: AppBar(
        title: const Text('Xác nhận lịch cá nhân'),
        leading: (GoRouter.maybeOf(context)?.canPop() ?? false)
            ? Semantics(
                label: 'Quay lại chỉnh hồ sơ',
                button: true,
                child: IconButton(
                  onPressed: isBusy ? null : () => context.pop(),
                  icon: const Icon(LucideIcons.arrowLeft),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                ),
              )
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Container(
                  key: const Key('custom_schedule_hero'),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: palette.bentoTodo,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: theme.colorScheme.primary,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'ƯU TIÊN THEO LỊCH CỦA BẠN',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: palette.accentSage,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Lịch cá nhân của riêng bạn',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: palette.inkPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Khởi tạo lịch ăn uống, uống nước và giấc ngủ theo đúng khung giờ bạn vừa thiết lập — không ép dùng bộ lịch mẫu.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.inkPrimary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(height: 1, color: palette.cardBorder),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        children: [
                          _SummaryMetric(
                            label: 'Thức dậy',
                            value: draft.userSettings.wakeTime,
                            palette: palette,
                          ),
                          _SummaryMetric(
                            label: 'Đi ngủ',
                            value: recommendation.estimatedBedtime,
                            palette: palette,
                          ),
                          _SummaryMetric(
                            label: 'Bữa chính',
                            value:
                                '${draft.userSettings.breakfastTime} · ${draft.userSettings.lunchTime} · ${draft.userSettings.dinnerTime}',
                            palette: palette,
                          ),
                          _SummaryMetric(
                            label: 'Nước/ngày',
                            value: '${recommendation.dailyWaterMl} ml',
                            palette: palette,
                          ),
                          _SummaryMetric(
                            label: 'Năng lượng',
                            value: '${recommendation.targetCalories} kcal',
                            palette: palette,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 54),
                        child: FilledButton(
                          key: const Key('apply_custom_schedule_button'),
                          onPressed:
                              isBusy ? null : () => _applyCustomSchedule(draft),
                          child: _applyingCustom
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Bắt đầu theo đúng lịch tôi vừa nhập',
                                  textAlign: TextAlign.center,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Hoặc tham khảo gợi ý mẫu (Tùy chọn)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.inkPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Nếu muốn có sẵn các mốc công việc/thói quen gợi ý, bạn có thể chọn mẫu dưới đây (vẫn giữ nguyên giờ thức dậy và giờ ăn của bạn).',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.inkSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  key: const Key('recommended_preset_hero'),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: palette.surfaceCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'ĐỀ XUẤT DÀNH RIÊNG CHO BẠN',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: palette.accentSage,
                          letterSpacing: 0.9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        recommendedPreset.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: palette.inkPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        recommendation.reason,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.inkSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 50),
                        child: FilledButton.tonal(
                          key: const Key('apply_recommended_preset_button'),
                          onPressed: isBusy
                              ? null
                              : () => _applyPreset(
                                    recommendedPreset.id,
                                    draft,
                                  ),
                          child: _applyingPresetId == recommendedPreset.id
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Áp dụng bộ lịch gợi ý & Bắt đầu',
                                  textAlign: TextAlign.center,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Material(
                  color: palette.surfaceCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: palette.cardBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      key: const Key('other_presets_expansion_tile'),
                      tilePadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      title: Text(
                        'Xem thêm ${otherPresets.length} bộ lịch mẫu khác',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: palette.inkPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        'Mọi mẫu đều giữ nguyên giờ thức dậy và giờ ăn bạn đã nhập.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.inkSecondary,
                        ),
                      ),
                      children: otherPresets.map((preset) {
                        final applyingThis = _applyingPresetId == preset.id;
                        return Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: palette.surfaceBase,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: palette.cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  preset.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: palette.inkPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  preset.description,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.inkSecondary,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(minHeight: 48),
                                  child: OutlinedButton(
                                    onPressed: isBusy
                                        ? null
                                        : () => _applyPreset(preset.id, draft),
                                    child: applyingThis
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(
                                            'Chọn mẫu ${preset.name}',
                                            textAlign: TextAlign.center,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.palette,
  });

  final String label;
  final String value;
  final BentoPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: palette.inkSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            color: palette.inkPrimary,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
