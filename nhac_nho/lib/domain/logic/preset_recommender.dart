// Logic thuần Dart gợi ý bộ lịch mẫu phù hợp và cá nhân hóa lịch nhắc từ hồ sơ người dùng.

import '../entities/body_profile.dart';
import '../entities/nutrition_plan.dart';
import '../entities/preset_profile.dart';
import '../entities/reminder.dart';
import '../entities/user_settings.dart';
import 'body_nutrition_analyzer.dart';
import 'sleep_planner.dart';
import 'work_meal_guide.dart';

class PresetRecommendationResult {
  const PresetRecommendationResult({
    required this.recommendedPresetId,
    required this.reason,
    required this.estimatedBedtime,
    required this.dailyWaterMl,
    required this.bmiCategory,
    required this.targetCalories,
  });

  final PresetId recommendedPresetId;
  final String reason;
  final String estimatedBedtime;
  final int dailyWaterMl;
  final String bmiCategory;
  final int targetCalories;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PresetRecommendationResult &&
        other.recommendedPresetId == recommendedPresetId &&
        other.reason == reason &&
        other.estimatedBedtime == estimatedBedtime &&
        other.dailyWaterMl == dailyWaterMl &&
        other.bmiCategory == bmiCategory &&
        other.targetCalories == targetCalories;
  }

  @override
  int get hashCode => Object.hash(
        recommendedPresetId,
        reason,
        estimatedBedtime,
        dailyWaterMl,
        bmiCategory,
        targetCalories,
      );
}

class PresetRecommender {
  const PresetRecommender._();

  static PresetRecommendationResult recommend({
    required String jobKey,
    required BodyProfile profile,
    required UserSettings settings,
  }) {
    final recommendedId = _resolvePresetId(
      jobKey: jobKey,
      profile: profile,
      settings: settings,
    );

    final wake = _parseClockTimeSafe(settings.wakeTime, const ClockTime(6, 30));
    final sleepPlan = SleepPlanner.calculate(
      wakeTime: wake,
      sleepHours: settings.sleepHours,
      fallAsleepBufferMin: settings.fallAsleepBufferMin,
      dinnerCutoffHours: settings.dinnerCutoffHours,
      caffeineCutoffHours: settings.caffeineCutoffHours,
      windDownMin: settings.windDownMin,
    );

    final nutritionPlan = BodyNutritionAnalyzer.analyze(
      profile,
      wakeTime: wake,
      bedtime: sleepPlan.bedtime,
    );

    final bedtimeStr = sleepPlan.bedtime.format24h();
    final reason = _buildReason(
      presetId: recommendedId,
      wakeTime: wake.format24h(),
      bedtime: bedtimeStr,
      nutritionPlan: nutritionPlan,
    );

    return PresetRecommendationResult(
      recommendedPresetId: recommendedId,
      reason: reason,
      estimatedBedtime: bedtimeStr,
      dailyWaterMl: nutritionPlan.dailyWaterMl,
      bmiCategory: nutritionPlan.bmiCategory,
      targetCalories: nutritionPlan.targetCalories,
    );
  }

  static List<Reminder> buildPersonalizedPresetReminders({
    required PresetId presetId,
    required UserSettings userSettings,
    required BodyProfile profile,
    required String createdAt,
  }) {
    final preset = WorkMealGuide.getPreset(presetId, createdAt: createdAt);

    final wake =
        _parseClockTimeSafe(userSettings.wakeTime, const ClockTime(6, 30));
    final breakfast =
        _parseClockTimeSafe(userSettings.breakfastTime, const ClockTime(7, 0));
    final lunch =
        _parseClockTimeSafe(userSettings.lunchTime, const ClockTime(12, 0));
    final afternoonSnack = _parseClockTimeSafe(
      userSettings.afternoonSnackTime,
      const ClockTime(16, 0),
    );
    final dinner =
        _parseClockTimeSafe(userSettings.dinnerTime, const ClockTime(18, 30));

    final initialSleep = SleepPlanner.calculate(
      wakeTime: wake,
      sleepHours: userSettings.sleepHours,
      fallAsleepBufferMin: userSettings.fallAsleepBufferMin,
      dinnerCutoffHours: userSettings.dinnerCutoffHours,
      caffeineCutoffHours: userSettings.caffeineCutoffHours,
      windDownMin: userSettings.windDownMin,
      dinnerTime: dinner,
    );

    final nutritionPlan = BodyNutritionAnalyzer.analyze(
      profile,
      wakeTime: wake,
      bedtime: initialSleep.bedtime,
      breakfastTime: breakfast,
      lunchTime: lunch,
      afternoonSnackTime: afternoonSnack,
      dinnerTime: dinner,
    );

    final sleepPlan = SleepPlanner.calculate(
      wakeTime: wake,
      sleepHours: userSettings.sleepHours,
      fallAsleepBufferMin: userSettings.fallAsleepBufferMin,
      dinnerCutoffHours: nutritionPlan.recommendedDinnerCutoffHours,
      caffeineCutoffHours: nutritionPlan.recommendedCaffeineCutoffHours,
      windDownMin: userSettings.windDownMin,
      dinnerTime: dinner,
    );

    final breakfastAdvice = _findMealAdvice(
      nutritionPlan.mealScheduleRecommendations,
      ['bữa sáng', 'bữa 1'],
    );
    final lunchAdvice = _findMealAdvice(
      nutritionPlan.mealScheduleRecommendations,
      ['bữa trưa', 'bữa 2'],
    );
    final snackAdvice = _findMealAdvice(
      nutritionPlan.mealScheduleRecommendations,
      ['bữa phụ chiều'],
    );
    final dinnerAdvice = _findMealAdvice(
      nutritionPlan.mealScheduleRecommendations,
      ['bữa tối', 'bữa 3'],
    );

    final morningWaterTime = wake.addMinutes(5);
    final waterInterval = userSettings.waterIntervalMin.clamp(30, 240);
    final waterStart = ClockTime(
      nutritionPlan.waterStartHour,
      nutritionPlan.waterStartMinute,
    );
    final waterEnd = ClockTime(
      nutritionPlan.waterEndHour,
      nutritionPlan.waterEndMinute,
    );

    var hasBreakfast = false;
    var hasLunch = false;
    var hasAfternoonSnack = false;
    var hasDinner = false;
    var hasPeriodicWater = false;
    var hasWindDown = false;
    var hasBedtime = false;

    final merged = <Reminder>[];

    for (final item in preset.reminders) {
      final lowerTitle = item.title.toLowerCase();

      if (item.category == ReminderCategory.meal) {
        if (lowerTitle.contains('bữa sáng')) {
          hasBreakfast = true;
          merged.add(
            item.copyWith(
              hour: breakfast.hour,
              minute: breakfast.minute,
              note: breakfastAdvice ?? item.note,
              createdAt: createdAt,
            ),
          );
          continue;
        }
        if (lowerTitle.contains('bữa trưa')) {
          hasLunch = true;
          merged.add(
            item.copyWith(
              hour: lunch.hour,
              minute: lunch.minute,
              note: lunchAdvice ?? item.note,
              createdAt: createdAt,
            ),
          );
          continue;
        }
        if (lowerTitle.contains('bữa phụ chiều')) {
          hasAfternoonSnack = true;
          merged.add(
            item.copyWith(
              hour: afternoonSnack.hour,
              minute: afternoonSnack.minute,
              note: snackAdvice ?? item.note,
              createdAt: createdAt,
            ),
          );
          continue;
        }
        if (lowerTitle.contains('bữa tối')) {
          hasDinner = true;
          merged.add(
            item.copyWith(
              hour: dinner.hour,
              minute: dinner.minute,
              note: dinnerAdvice ?? item.note,
              createdAt: createdAt,
            ),
          );
          continue;
        }
      }

      if (item.category == ReminderCategory.hydration) {
        if (item.repeat == RepeatType.interval) {
          hasPeriodicWater = true;
          merged.add(
            item.copyWith(
              hour: waterStart.hour,
              minute: waterStart.minute,
              intervalMinutes: waterInterval,
              endHour: waterEnd.hour,
              endMinute: waterEnd.minute,
              note:
                  'Mục tiêu ${nutritionPlan.dailyWaterMl}ml/ngày (~200ml mỗi $waterInterval phút trong khung ${waterStart.format24h()}–${waterEnd.format24h()}).',
              createdAt: createdAt,
            ),
          );
          continue;
        }
        if (lowerTitle.contains('caffeine')) {
          merged.add(
            item.copyWith(
              hour: sleepPlan.caffeineCutoff.hour,
              minute: sleepPlan.caffeineCutoff.minute,
              note:
                  'Ngừng cà phê, trà đậm ${nutritionPlan.recommendedCaffeineCutoffHours.toStringAsFixed(0)} giờ trước giờ ngủ (${sleepPlan.bedtime.format24h()}).',
              createdAt: createdAt,
            ),
          );
          continue;
        }
        if (lowerTitle.contains('nước ấm') || lowerTitle.contains('thức')) {
          merged.add(
            item.copyWith(
              hour: morningWaterTime.hour,
              minute: morningWaterTime.minute,
              note:
                  'Uống 200–250ml nước ấm ngay sau khi thức giấc lúc ${wake.format24h()} để kích hoạt trao đổi chất.',
              createdAt: createdAt,
            ),
          );
          continue;
        }
      }

      if (item.category == ReminderCategory.sleep) {
        if (lowerTitle.contains('ngủ trưa') || lowerTitle.contains('nghỉ trưa')) {
          final napTime = lunch.addMinutes(60);
          merged.add(
            item.copyWith(
              hour: napTime.hour,
              minute: napTime.minute,
              createdAt: createdAt,
            ),
          );
          continue;
        }
        if (lowerTitle.contains('ngừng ăn tối')) {
          merged.add(
            item.copyWith(
              hour: sleepPlan.dinnerStop.hour,
              minute: sleepPlan.dinnerStop.minute,
              note:
                  'Kết thúc ăn ${nutritionPlan.recommendedDinnerCutoffHours.toStringAsFixed(1)} giờ trước ngủ để dạ dày nghỉ ngơi.',
              createdAt: createdAt,
            ),
          );
          continue;
        }
        if (lowerTitle.contains('đi ngủ đúng giờ')) {
          hasBedtime = true;
          merged.add(
            item.copyWith(
              hour: sleepPlan.bedtime.hour,
              minute: sleepPlan.bedtime.minute,
              note:
                  'Lên giường lúc ${sleepPlan.bedtime.format24h()} để ngủ đủ ${userSettings.sleepHours} giờ và thức dậy lúc ${wake.format24h()}.',
              createdAt: createdAt,
            ),
          );
          continue;
        }
        if (lowerTitle.contains('chuẩn bị') ||
            lowerTitle.contains('ngâm chân') ||
            lowerTitle.contains('màn hình')) {
          hasWindDown = true;
          merged.add(
            item.copyWith(
              hour: sleepPlan.windDown.hour,
              minute: sleepPlan.windDown.minute,
              note: nutritionPlan.sleepAdviceNote,
              createdAt: createdAt,
            ),
          );
          continue;
        }
      }

      if (item.category == ReminderCategory.medication &&
          item.mealTiming == 'afterMeal30m') {
        final medTime = breakfast.addMinutes(30);
        merged.add(
          item.copyWith(
            hour: medTime.hour,
            minute: medTime.minute,
            createdAt: createdAt,
          ),
        );
        continue;
      }

      merged.add(item.copyWith(createdAt: createdAt));
    }

    // Bổ sung các mốc cốt lõi nếu bộ mẫu gốc không có sẵn.
    if (!hasBreakfast) {
      merged.add(
        Reminder(
          title: 'Bữa sáng cân bằng',
          note: breakfastAdvice ?? 'Bữa sáng đủ đạm và tinh bột chậm.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: breakfast.hour,
          minute: breakfast.minute,
          repeat: RepeatType.daily,
          createdAt: createdAt,
        ),
      );
    }
    if (!hasLunch) {
      merged.add(
        Reminder(
          title: 'Bữa trưa chuẩn đĩa ăn',
          note: lunchAdvice ?? nutritionPlan.plateRatioText,
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: lunch.hour,
          minute: lunch.minute,
          repeat: RepeatType.daily,
          createdAt: createdAt,
        ),
      );
    }
    if (!hasAfternoonSnack) {
      merged.add(
        Reminder(
          title: 'Bữa phụ chiều nhẹ',
          note: snackAdvice ?? 'Sữa chua không đường, trái cây ít ngọt hoặc hạt.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: afternoonSnack.hour,
          minute: afternoonSnack.minute,
          repeat: RepeatType.daily,
          createdAt: createdAt,
        ),
      );
    }
    if (!hasDinner) {
      merged.add(
        Reminder(
          title: 'Bữa tối nhẹ bụng',
          note: dinnerAdvice ?? nutritionPlan.plateRatioText,
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: dinner.hour,
          minute: dinner.minute,
          repeat: RepeatType.daily,
          createdAt: createdAt,
        ),
      );
    }
    if (!hasPeriodicWater) {
      merged.add(
        Reminder(
          title: 'Uống nước định kỳ (${nutritionPlan.dailyWaterMl}ml/ngày)',
          note:
              'Mục tiêu ${nutritionPlan.dailyWaterMl}ml/ngày (~200ml mỗi $waterInterval phút trong khung ${waterStart.format24h()}–${waterEnd.format24h()}).',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: waterStart.hour,
          minute: waterStart.minute,
          repeat: RepeatType.interval,
          intervalMinutes: waterInterval,
          endHour: waterEnd.hour,
          endMinute: waterEnd.minute,
          createdAt: createdAt,
        ),
      );
    }
    if (!hasWindDown) {
      merged.add(
        Reminder(
          title: 'Chuẩn bị đi ngủ',
          note: nutritionPlan.sleepAdviceNote,
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: sleepPlan.windDown.hour,
          minute: sleepPlan.windDown.minute,
          repeat: RepeatType.daily,
          createdAt: createdAt,
        ),
      );
    }
    if (!hasBedtime) {
      merged.add(
        Reminder(
          title: 'Đi ngủ đúng giờ',
          note:
              'Lên giường lúc ${sleepPlan.bedtime.format24h()} để ngủ đủ ${userSettings.sleepHours} giờ và thức dậy lúc ${wake.format24h()}.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: sleepPlan.bedtime.hour,
          minute: sleepPlan.bedtime.minute,
          repeat: RepeatType.daily,
          createdAt: createdAt,
        ),
      );
    }

    // Bổ sung bữa phụ chuyên biệt từ BodyProfile (tập gym, trào ngược, tăng cân).
    for (final rec in nutritionPlan.mealScheduleRecommendations) {
      final lower = rec.title.toLowerCase();
      final isSpecialized = lower.contains('pre-workout') ||
          lower.contains('post-workout') ||
          lower.contains('bữa phụ sáng') ||
          lower.contains('đi bộ nhẹ');
      if (isSpecialized) {
        merged.add(
          Reminder(
            title: rec.title,
            note: rec.foodAdvice,
            category: rec.category,
            isRoutine: true,
            hour: rec.hour,
            minute: rec.minute,
            repeat: RepeatType.daily,
            createdAt: createdAt,
          ),
        );
      }
    }

    merged.sort((a, b) {
      final h = a.hour.compareTo(b.hour);
      if (h != 0) return h;
      final m = a.minute.compareTo(b.minute);
      if (m != 0) return m;
      return a.priority.compareTo(b.priority);
    });

    return merged;
  }

  static PresetId _resolvePresetId({
    required String jobKey,
    required BodyProfile profile,
    required UserSettings settings,
  }) {
    if (profile.age <= 11 ||
        (settings.personaMode == ExperiencePersona.kidsFun &&
            profile.age <= 11)) {
      return PresetId.kidsPrimary;
    }
    if (profile.age >= 12 && profile.age <= 15) {
      return PresetId.kidsTeen;
    }
    if (profile.age >= 60 ||
        settings.personaMode == ExperiencePersona.seniorEasy) {
      return PresetId.seniorHealth;
    }

    final normalized = jobKey.trim().toLowerCase();
    return switch (normalized) {
      'office_coder' ||
      'officecoder' ||
      'office' ||
      'coder' ||
      'it' ||
      'developer' ||
      'van_phong' =>
        PresetId.officeCoder,
      'student' || 'hoc_sinh' || 'sinh_vien' => PresetId.student,
      'freelancer' || 'creative' || 'tu_do' => PresetId.freelancer,
      'model_aesthetic' ||
      'modelaesthetic' ||
      'model' ||
      'aesthetic' ||
      'nguoi_mau' =>
        PresetId.modelAesthetic,
      'homemaker_parent' ||
      'homemakerparent' ||
      'homemaker' ||
      'parent' ||
      'noi_tro' =>
        PresetId.homemakerParent,
      'active_worker' ||
      'activeworker' ||
      'worker' ||
      'driver' ||
      'tai_xe' ||
      'lao_dong' =>
        PresetId.activeWorker,
      'senior_health' ||
      'seniorhealth' ||
      'senior' ||
      'nguoi_lon_tuoi' =>
        PresetId.seniorHealth,
      'kids_primary' || 'kidsprimary' => PresetId.kidsPrimary,
      'kids_teen' || 'kidsteen' => PresetId.kidsTeen,
      _ => PresetId.officeCoder,
    };
  }

  static String _buildReason({
    required PresetId presetId,
    required String wakeTime,
    required String bedtime,
    required NutritionPlan nutritionPlan,
  }) {
    return 'Phù hợp với nhóm ${presetId.displayName}, lịch thức dậy $wakeTime '
        '(dự kiến đi ngủ $bedtime), thể trạng BMI ${nutritionPlan.bmi} '
        '(${nutritionPlan.bmiCategory}), mục tiêu khoảng '
        '${nutritionPlan.targetCalories} kcal và ${nutritionPlan.dailyWaterMl}ml nước mỗi ngày.';
  }

  static String? _findMealAdvice(
    List<MealRecommendation> recommendations,
    List<String> keywords,
  ) {
    for (final rec in recommendations) {
      final lower = rec.title.toLowerCase();
      for (final kw in keywords) {
        if (lower.contains(kw)) {
          return rec.foodAdvice;
        }
      }
    }
    return null;
  }

  static ClockTime _parseClockTimeSafe(String raw, ClockTime fallback) {
    try {
      return ClockTime.parse(raw);
    } catch (_) {
      return fallback;
    }
  }
}
