// Trình hướng dẫn thiết lập hồ sơ cá nhân 3 bước bắt buộc trước khi gợi ý bộ lịch mẫu.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../core/time_utils.dart';
import '../../domain/entities/body_profile.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/logic/body_nutrition_analyzer.dart';
import '../../domain/logic/sleep_planner.dart';
import '../theme/app_theme.dart';

class OnboardingDraft {
  const OnboardingDraft({
    required this.jobKey,
    required this.userSettings,
    required this.bodyProfile,
  });

  final String jobKey;
  final UserSettings userSettings;
  final BodyProfile bodyProfile;
}

class _JobOption {
  const _JobOption(this.key, this.label);

  final String key;
  final String label;
}

const _jobOptions = <_JobOption>[
  _JobOption('office_coder', 'Văn phòng / IT'),
  _JobOption('student', 'Học sinh / Sinh viên'),
  _JobOption('freelancer', 'Tự do / Sáng tạo'),
  _JobOption('model_aesthetic', 'Người mẫu / Giữ dáng'),
  _JobOption('homemaker_parent', 'Nội trợ / Gia đình'),
  _JobOption('active_worker', 'Tài xế / Lao động thể chất'),
  _JobOption('senior_health', 'Người lớn tuổi / Dưỡng sinh'),
  _JobOption('kids_primary', 'Trẻ tiểu học (6–11 tuổi)'),
  _JobOption('kids_teen', 'Thiếu niên (12–15 tuổi)'),
];

class OnboardingWizardScreen extends ConsumerStatefulWidget {
  const OnboardingWizardScreen({super.key});

  @override
  ConsumerState<OnboardingWizardScreen> createState() =>
      _OnboardingWizardScreenState();
}

class _OnboardingWizardScreenState
    extends ConsumerState<OnboardingWizardScreen> {
  final _scrollController = ScrollController();

  int _step = 0; // 0, 1, 2
  bool _initialized = false;

  String _jobKey = 'office_coder';
  UserSettings _settings = const UserSettings();
  BodyProfile _profile = const BodyProfile();

  @override
  void initState() {
    super.initState();
    _hydrateFromExistingState();
  }

  void _hydrateFromExistingState() {
    if (_initialized) return;
    _initialized = true;
    final savedSettings = ref.read(userSettingsProvider).value;
    final savedProfile = ref.read(bodyProfileProvider).value;
    final account = ref.read(authControllerProvider).value;

    if (savedSettings != null) {
      _settings = savedSettings;
    }
    if (savedProfile != null) {
      _profile = savedProfile;
    }
    if (account != null) {
      _settings = _settings.copyWith(personaMode: account.personaMode);
      if (account.jobTitle != null && account.jobTitle!.isNotEmpty) {
        _jobKey = account.jobTitle!;
      } else if (account.personaMode == ExperiencePersona.seniorEasy) {
        _jobKey = 'senior_health';
        if (_profile.age < 60) {
          _profile = _profile.copyWith(age: 65);
        }
      } else if (account.personaMode == ExperiencePersona.kidsFun) {
        _jobKey = 'kids_primary';
        if (_profile.age > 15) {
          _profile = _profile.copyWith(age: 9);
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _goToStep(int nextStep) {
    setState(() => _step = nextStep);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _pickTime({
    required String currentHhmm,
    required ValueChanged<String> onSelected,
  }) async {
    final parsed = _parseClockSafe(currentHhmm, const ClockTime(7, 0));
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: parsed.hour, minute: parsed.minute),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null) return;
    onSelected(TimeUtils.format24h(picked.hour, picked.minute));
  }

  ClockTime _parseClockSafe(String raw, ClockTime fallback) {
    try {
      return ClockTime.parse(raw);
    } catch (_) {
      return fallback;
    }
  }

  void _handleNext() {
    if (_step < 2) {
      _goToStep(_step + 1);
      return;
    }
    final draft = OnboardingDraft(
      jobKey: _jobKey,
      userSettings: _settings,
      bodyProfile: _profile,
    );
    context.push('/onboarding/presets', extra: draft);
  }

  void _handleBack() {
    if (_step > 0) {
      _goToStep(_step - 1);
    } else if (GoRouter.maybeOf(context)?.canPop() ?? false) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BentoPalette.of(context, persona: _settings.personaMode);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final eyebrow = switch (_step) {
      0 => 'BƯỚC 1 / 3 · CÔNG VIỆC & GIẤC NGỦ',
      1 => 'BƯỚC 2 / 3 · ĂN UỐNG & DINH DƯỠNG',
      _ => 'BƯỚC 3 / 3 · THỂ TRẠNG & MỤC TIÊU',
    };

    final title = switch (_step) {
      0 => 'Nhịp làm việc & giờ thức dậy',
      1 => 'Khung giờ ăn & chế độ dinh dưỡng',
      _ => 'Chỉ số cơ thể & mục tiêu sức khỏe',
    };

    final primaryCtaLabel = switch (_step) {
      0 => 'Tiếp tục: Giờ ăn & Dinh dưỡng',
      1 => 'Tiếp tục: Thể trạng & Mục tiêu',
      _ => 'Xem bộ lịch gợi ý cho bạn',
    };

    return Scaffold(
      backgroundColor: palette.surfaceBase,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          if (_step > 0 ||
                              (GoRouter.maybeOf(context)?.canPop() ??
                                  false)) ...[
                            Semantics(
                              label: 'Quay lại bước trước',
                              button: true,
                              child: IconButton(
                                key: const Key('onboarding_back_button'),
                                onPressed: _handleBack,
                                icon: const Icon(LucideIcons.arrowLeft),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: _ThreeStepProgressBar(
                              currentStep: _step,
                              palette: palette,
                              reduceMotion: reduceMotion,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        eyebrow,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: palette.accentSage,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: palette.inkPrimary,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    child: switch (_step) {
                      0 => _buildStep1(theme, palette),
                      1 => _buildStep2(theme, palette),
                      _ => _buildStep3(theme, palette),
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: BoxDecoration(
                    color: palette.surfaceBase,
                    border: Border(
                      top: BorderSide(color: palette.cardBorder),
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 54),
                    child: FilledButton(
                      key: const Key('onboarding_next_button'),
                      onPressed: _handleNext,
                      child: Text(
                        primaryCtaLabel,
                        textAlign: TextAlign.center,
                      ),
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

  Widget _buildStep1(ThemeData theme, BentoPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel(
          text: 'NHÓM CÔNG VIỆC / ĐỐI TƯỢNG',
          palette: palette,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _jobOptions.map((option) {
            final selected = _jobKey == option.key;
            return _WizardChoiceChip(
              key: Key('job_chip_${option.key}'),
              label: option.label,
              selected: selected,
              palette: palette,
              onTap: () => setState(() => _jobKey = option.key),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        _SectionLabel(
          text: 'CA LÀM VIỆC / LỊCH SINH HOẠT',
          palette: palette,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _WizardChoiceChip(
              label: 'Ban ngày',
              selected: _profile.workShift == WorkShift.dayShift,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  workShift: WorkShift.dayShift,
                ),
              ),
            ),
            _WizardChoiceChip(
              label: 'Ca đêm',
              selected: _profile.workShift == WorkShift.nightShift,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  workShift: WorkShift.nightShift,
                ),
              ),
            ),
            _WizardChoiceChip(
              label: 'Xoay ca',
              selected: _profile.workShift == WorkShift.rotatingShift,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  workShift: WorkShift.rotatingShift,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _SectionLabel(
          text: 'GIỜ THỨC DẬY & MỤC TIÊU NGỦ',
          palette: palette,
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TimePickerRow(
                key: const Key('picker_wake_time'),
                label: 'Giờ thức dậy',
                timeValue: _settings.wakeTime,
                palette: palette,
                onTap: () => _pickTime(
                  currentHhmm: _settings.wakeTime,
                  onSelected: (v) => setState(
                    () => _settings = _settings.copyWith(wakeTime: v),
                  ),
                ),
              ),
              Divider(height: 1, color: palette.cardBorder),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Số giờ ngủ mục tiêu',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: palette.inkPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${_settings.sleepHours.toStringAsFixed(1)} giờ',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _settings.sleepHours.clamp(6.0, 10.0),
                      min: 6.0,
                      max: 10.0,
                      divisions: 8,
                      label: '${_settings.sleepHours.toStringAsFixed(1)}h',
                      onChanged: (v) {
                        setState(
                          () => _settings = _settings.copyWith(sleepHours: v),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep2(ThemeData theme, BentoPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel(
          text: 'KHUNG GIỜ ĂN TRONG NGÀY (24H)',
          palette: palette,
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            children: [
              _TimePickerRow(
                key: const Key('picker_breakfast_time'),
                label: 'Bữa sáng',
                timeValue: _settings.breakfastTime,
                palette: palette,
                onTap: () => _pickTime(
                  currentHhmm: _settings.breakfastTime,
                  onSelected: (v) => setState(
                    () => _settings = _settings.copyWith(breakfastTime: v),
                  ),
                ),
              ),
              Divider(height: 1, color: palette.cardBorder),
              _TimePickerRow(
                key: const Key('picker_lunch_time'),
                label: 'Bữa trưa',
                timeValue: _settings.lunchTime,
                palette: palette,
                onTap: () => _pickTime(
                  currentHhmm: _settings.lunchTime,
                  onSelected: (v) => setState(
                    () => _settings = _settings.copyWith(lunchTime: v),
                  ),
                ),
              ),
              Divider(height: 1, color: palette.cardBorder),
              _TimePickerRow(
                key: const Key('picker_snack_time'),
                label: 'Bữa phụ chiều',
                timeValue: _settings.afternoonSnackTime,
                palette: palette,
                onTap: () => _pickTime(
                  currentHhmm: _settings.afternoonSnackTime,
                  onSelected: (v) => setState(
                    () => _settings = _settings.copyWith(afternoonSnackTime: v),
                  ),
                ),
              ),
              Divider(height: 1, color: palette.cardBorder),
              _TimePickerRow(
                key: const Key('picker_dinner_time'),
                label: 'Bữa tối',
                timeValue: _settings.dinnerTime,
                palette: palette,
                onTap: () => _pickTime(
                  currentHhmm: _settings.dinnerTime,
                  onSelected: (v) => setState(
                    () => _settings = _settings.copyWith(dinnerTime: v),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _SectionLabel(
          text: 'CHẾ ĐỘ ĂN',
          palette: palette,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _WizardChoiceChip(
              label: 'Ăn đa dạng',
              selected: _profile.dietType == DietType.omnivore,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(dietType: DietType.omnivore),
              ),
            ),
            _WizardChoiceChip(
              label: 'Chay trứng sữa',
              selected: _profile.dietType == DietType.vegetarian,
              palette: palette,
              onTap: () => setState(
                () =>
                    _profile = _profile.copyWith(dietType: DietType.vegetarian),
              ),
            ),
            _WizardChoiceChip(
              label: 'Thuần chay',
              selected: _profile.dietType == DietType.vegan,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(dietType: DietType.vegan),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _SectionLabel(
          text: 'LƯU Ý SỨC KHỎE',
          palette: palette,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _WizardChoiceChip(
              label: 'Bình thường',
              selected: _profile.condition == HealthCondition.none,
              palette: palette,
              onTap: () => setState(
                () => _profile =
                    _profile.copyWith(condition: HealthCondition.none),
              ),
            ),
            _WizardChoiceChip(
              label: 'Đau dạ dày',
              selected: _profile.condition == HealthCondition.stomachReflux,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  condition: HealthCondition.stomachReflux,
                ),
              ),
            ),
            _WizardChoiceChip(
              label: 'Đường huyết',
              selected: _profile.condition == HealthCondition.bloodSugar,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  condition: HealthCondition.bloodSugar,
                ),
              ),
            ),
            _WizardChoiceChip(
              label: 'Lớn tuổi / Tim mạch',
              selected: _profile.condition == HealthCondition.seniorCardio,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  condition: HealthCondition.seniorCardio,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep3(ThemeData theme, BentoPalette palette) {
    final wake = _parseClockSafe(_settings.wakeTime, const ClockTime(6, 30));
    final sleepPlan = SleepPlanner.calculate(
      wakeTime: wake,
      sleepHours: _settings.sleepHours,
      fallAsleepBufferMin: _settings.fallAsleepBufferMin,
      dinnerCutoffHours: _settings.dinnerCutoffHours,
      caffeineCutoffHours: _settings.caffeineCutoffHours,
      windDownMin: _settings.windDownMin,
    );
    final nutrition = BodyNutritionAnalyzer.analyze(
      _profile,
      wakeTime: wake,
      bedtime: sleepPlan.bedtime,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LiveBentoPreviewStrip(
          bmi: nutrition.bmi,
          bmiCategory: nutrition.bmiCategory,
          targetCalories: nutrition.targetCalories,
          dailyWaterMl: nutrition.dailyWaterMl,
          bedtime: sleepPlan.bedtime.format24h(),
          palette: palette,
        ),
        const SizedBox(height: 24),
        _SectionLabel(text: 'GIỚI TÍNH', palette: palette),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _WizardChoiceChip(
              label: 'Nam',
              selected: _profile.gender == Gender.male,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(gender: Gender.male),
              ),
            ),
            _WizardChoiceChip(
              label: 'Nữ',
              selected: _profile.gender == Gender.female,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(gender: Gender.female),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MetricSliderRow(
                label: 'Tuổi',
                valueText: '${_profile.age} tuổi',
                value: _profile.age.toDouble().clamp(6, 90),
                min: 6,
                max: 90,
                divisions: 84,
                palette: palette,
                onChanged: (v) => setState(
                  () => _profile = _profile.copyWith(age: v.round()),
                ),
              ),
              Divider(height: 16, color: palette.cardBorder),
              _MetricSliderRow(
                label: 'Chiều cao',
                valueText: '${_profile.heightCm.round()} cm',
                value: _profile.heightCm.clamp(100, 210),
                min: 100,
                max: 210,
                divisions: 110,
                palette: palette,
                onChanged: (v) => setState(
                  () => _profile = _profile.copyWith(
                    heightCm: v.roundToDouble(),
                  ),
                ),
              ),
              Divider(height: 16, color: palette.cardBorder),
              _MetricSliderRow(
                label: 'Cân nặng',
                valueText: '${_profile.weightKg.round()} kg',
                value: _profile.weightKg.clamp(18, 150),
                min: 18,
                max: 150,
                divisions: 132,
                palette: palette,
                onChanged: (v) => setState(
                  () => _profile = _profile.copyWith(
                    weightKg: v.roundToDouble(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _SectionLabel(text: 'MỨC ĐỘ VẬN ĐỘNG', palette: palette),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _WizardChoiceChip(
              label: 'Ít vận động',
              selected: _profile.activityLevel == ActivityLevel.sedentary,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  activityLevel: ActivityLevel.sedentary,
                ),
              ),
            ),
            _WizardChoiceChip(
              label: 'Vận động nhẹ',
              selected: _profile.activityLevel == ActivityLevel.light,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  activityLevel: ActivityLevel.light,
                ),
              ),
            ),
            _WizardChoiceChip(
              label: 'Trung bình',
              selected: _profile.activityLevel == ActivityLevel.moderate,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  activityLevel: ActivityLevel.moderate,
                ),
              ),
            ),
            _WizardChoiceChip(
              label: 'Năng động',
              selected: _profile.activityLevel == ActivityLevel.active,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  activityLevel: ActivityLevel.active,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _SectionLabel(text: 'MỤC TIÊU THỂ TRẠNG', palette: palette),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _WizardChoiceChip(
              label: 'Giảm cân',
              selected: _profile.goal == FitnessGoal.loseWeight,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  goal: FitnessGoal.loseWeight,
                ),
              ),
            ),
            _WizardChoiceChip(
              label: 'Giữ cân / Khỏe mạnh',
              selected: _profile.goal == FitnessGoal.maintain,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(goal: FitnessGoal.maintain),
              ),
            ),
            _WizardChoiceChip(
              label: 'Tăng cân / Tăng cơ',
              selected: _profile.goal == FitnessGoal.gainWeight,
              palette: palette,
              onTap: () => setState(
                () => _profile = _profile.copyWith(
                  goal: FitnessGoal.gainWeight,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Material(
          color: palette.surfaceCard,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: palette.cardBorder),
          ),
          child: SwitchListTile(
            title: Text(
              'Có tập gym / thể thao định kỳ',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: palette.inkPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Tự động bổ sung gợi ý bữa phụ trước & sau tập',
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.inkSecondary,
              ),
            ),
            value: _profile.isGymGoer,
            onChanged: (v) => setState(
              () => _profile = _profile.copyWith(isGymGoer: v),
            ),
          ),
        ),
      ],
    );
  }
}

class _ThreeStepProgressBar extends StatelessWidget {
  const _ThreeStepProgressBar({
    required this.currentStep,
    required this.palette,
    required this.reduceMotion,
  });

  final int currentStep;
  final BentoPalette palette;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final activeColor = Theme.of(context).colorScheme.primary;
    return Row(
      children: List.generate(3, (index) {
        final filled = index <= currentStep;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index < 2 ? 8 : 0),
            child: AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              height: 6,
              decoration: BoxDecoration(
                color: filled ? activeColor : palette.cardBorder,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.text,
    required this.palette,
  });

  final String text;
  final BentoPalette palette;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: palette.inkSecondary,
            letterSpacing: 0.9,
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _WizardChoiceChip extends StatelessWidget {
  const _WizardChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final BentoPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? palette.accentSageSoft : palette.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : palette.cardBorder,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(
                  LucideIcons.check,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: palette.inkPrimary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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

class _TimePickerRow extends StatelessWidget {
  const _TimePickerRow({
    super.key,
    required this.label,
    required this.timeValue,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final String timeValue;
  final BentoPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$label, $timeValue',
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: palette.inkPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  timeValue,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: palette.inkSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricSliderRow extends StatelessWidget {
  const _MetricSliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.palette,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final BentoPalette palette;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: palette.inkPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              valueText,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          label: valueText,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _LiveBentoPreviewStrip extends StatelessWidget {
  const _LiveBentoPreviewStrip({
    required this.bmi,
    required this.bmiCategory,
    required this.targetCalories,
    required this.dailyWaterMl,
    required this.bedtime,
    required this.palette,
  });

  final double bmi;
  final String bmiCategory;
  final int targetCalories;
  final int dailyWaterMl;
  final String bedtime;
  final BentoPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('onboarding_live_preview'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.bentoTodo,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CHỈ SỐ ƯỚC TÍNH TỨC THỜI',
            style: theme.textTheme.labelSmall?.copyWith(
              color: palette.inkSecondary,
              letterSpacing: 0.9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              _PreviewStatItem(
                label: 'BMI châu Á',
                value: '${bmi.toStringAsFixed(1)} · $bmiCategory',
                palette: palette,
              ),
              _PreviewStatItem(
                label: 'Năng lượng',
                value: '$targetCalories kcal',
                palette: palette,
              ),
              _PreviewStatItem(
                label: 'Nước/ngày',
                value: '$dailyWaterMl ml',
                palette: palette,
              ),
              _PreviewStatItem(
                label: 'Giờ đi ngủ',
                value: bedtime,
                palette: palette,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewStatItem extends StatelessWidget {
  const _PreviewStatItem({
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
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
