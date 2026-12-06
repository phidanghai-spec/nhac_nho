// Logic thuần Dart phân tích thể trạng, chế độ ăn, ca làm việc và lịch tập gym.

import 'dart:math' as math;

import '../entities/body_profile.dart';
import '../entities/nutrition_plan.dart';
import '../entities/reminder.dart';
import 'adaptive_food_catalog.dart';
import 'sleep_planner.dart';

class BodyNutritionAnalyzer {
  const BodyNutritionAnalyzer._();

  static NutritionPlan analyze(
    BodyProfile profile, {
    required ClockTime wakeTime,
    required ClockTime bedtime,
    ClockTime? breakfastTime,
    ClockTime? lunchTime,
    ClockTime? afternoonSnackTime,
    ClockTime? dinnerTime,
  }) {
    final heightM = profile.heightCm / 100.0;
    final bmiRaw = profile.weightKg / (heightM * heightM);
    final bmi = double.parse(bmiRaw.toStringAsFixed(1));
    final bmiCategory = _classifyAsianBmi(bmi);

    final bmrRaw = profile.gender == Gender.male
        ? (10 * profile.weightKg +
            6.25 * profile.heightCm -
            5 * profile.age +
            5)
        : (10 * profile.weightKg +
            6.25 * profile.heightCm -
            5 * profile.age -
            161);
    final bmr = bmrRaw.round();
    final tdee = (bmrRaw * profile.activityLevel.multiplier).round();

    final targetCalories = switch (profile.goal) {
      FitnessGoal.loseWeight => math.max(1200, tdee - 400),
      FitnessGoal.maintain => tdee,
      FitnessGoal.gainWeight => tdee + 350,
    };

    final proteinMin =
        ((profile.isGymGoer ? 1.6 : 1.0) * profile.weightKg).round();
    final proteinMax =
        ((profile.isGymGoer ? 2.2 : 1.3) * profile.weightKg).round();

    final plateRatioText = _buildPlateRatioText(profile);

    final activityWaterBonus =
        (profile.activityLevel == ActivityLevel.moderate ||
                profile.activityLevel == ActivityLevel.active)
            ? 400
            : 0;
    final gymWaterBonus = profile.isGymGoer ? 600 : 0;
    final dailyWaterMl =
        (profile.weightKg * 35).round() + activityWaterBonus + gymWaterBonus;

    final timesPerDay = (dailyWaterMl / 220.0).clamp(6.0, 12.0);
    final rawInterval = ((780.0 / timesPerDay) / 15.0).round() * 15;
    final adjustedInterval =
        profile.isGymGoer ? rawInterval - 15 : rawInterval;
    final waterIntervalMin = adjustedInterval.clamp(45, 150);

    final isNightSchedule = profile.workShift == WorkShift.nightShift ||
        (profile.workShift == WorkShift.rotatingShift &&
            wakeTime.hour >= 13 &&
            wakeTime.hour <= 21);

    final waterStart = wakeTime.addMinutes(isNightSchedule ? 15 : 5);
    var waterEnd = bedtime.subtractMinutes(isNightSchedule ? 90 : 120);
    if (!isNightSchedule &&
        (profile.condition == HealthCondition.seniorCardio ||
            profile.age >= 60)) {
      waterEnd = const ClockTime(19, 30);
    }

    final recommendedDinnerCutoffHours = _resolveDinnerCutoff(profile);
    final recommendedCaffeineCutoffHours = isNightSchedule ? 7.0 : 8.0;
    final sleepAdviceNote = _buildSleepAdviceNote(profile, isNightSchedule);

    final recommendations = _buildMealRecommendations(
      profile: profile,
      wakeTime: wakeTime,
      bedtime: bedtime,
      isNightSchedule: isNightSchedule,
      dinnerCutoffHours: recommendedDinnerCutoffHours,
      breakfastTime: breakfastTime,
      lunchTime: lunchTime,
      afternoonSnackTime: afternoonSnackTime,
      dinnerTime: dinnerTime,
    );

    return NutritionPlan(
      bmi: bmi,
      bmiCategory: bmiCategory,
      bmr: bmr,
      tdee: tdee,
      targetCalories: targetCalories,
      dailyProteinGramsMin: proteinMin,
      dailyProteinGramsMax: proteinMax,
      plateRatioText: plateRatioText,
      dailyWaterMl: dailyWaterMl,
      waterIntervalMin: waterIntervalMin,
      waterStartHour: waterStart.hour,
      waterStartMinute: waterStart.minute,
      waterEndHour: waterEnd.hour,
      waterEndMinute: waterEnd.minute,
      recommendedDinnerCutoffHours: recommendedDinnerCutoffHours,
      recommendedCaffeineCutoffHours: recommendedCaffeineCutoffHours,
      sleepAdviceNote: sleepAdviceNote,
      mealScheduleRecommendations: recommendations,
    );
  }

  static String _classifyAsianBmi(double bmi) {
    if (bmi < 18.5) return 'Thiếu cân';
    if (bmi < 23.0) return 'Cân đối';
    if (bmi < 25.0) return 'Thừa cân';
    return 'Béo phì';
  }

  static double _resolveDinnerCutoff(BodyProfile profile) {
    if (profile.condition == HealthCondition.stomachReflux) {
      return 4.0;
    }
    if (profile.goal == FitnessGoal.loseWeight ||
        profile.condition == HealthCondition.bloodSugar) {
      return 3.5;
    }
    return 3.0;
  }

  static String _buildPlateRatioText(BodyProfile profile) {
    if (profile.goal == FitnessGoal.loseWeight ||
        profile.condition == HealthCondition.bloodSugar) {
      return '1/2 rau xanh · 1/4 đạm · 1/4 tinh bột chậm (ăn rau trước)';
    }
    if (profile.goal == FitnessGoal.gainWeight) {
      return '1/3 rau củ · 1/3 đạm · 1/3 tinh bột phức hợp';
    }
    return '1/2 rau xanh & củ quả · 1/4 đạm · 1/4 tinh bột vừa phải';
  }

  static String _buildSleepAdviceNote(
    BodyProfile profile,
    bool isNightSchedule,
  ) {
    if (isNightSchedule) {
      return 'Ca đêm ngủ ban ngày: Đeo kính râm khi tan ca tránh nắng gắt, '
          'kéo rèm cản sáng tuyệt đối (Blackout) và giữ phòng mát 24–26°C.';
    }
    if (profile.condition == HealthCondition.stomachReflux) {
      return 'Kê cao gối đầu nhẹ 10–15 cm nếu dễ trào ngược, không nằm ngay sau ăn.';
    }
    return 'Tắt màn hình xanh trước ngủ 45 phút, giữ phòng tối và yên tĩnh.';
  }

  static String _catalogAdviceForSlot(
    BodyProfile profile,
    MealSlot slot, {
    int variantIndex = 0,
  }) {
    final suggestion = AdaptiveFoodCatalog.swapMealOption(
      slot: slot,
      profile: profile,
      focusMode: profile.dailyFocusMode,
      variantIndex: variantIndex,
    );
    return AdaptiveFoodCatalog.formatNote(suggestion);
  }

  static List<MealRecommendation> _buildMealRecommendations({
    required BodyProfile profile,
    required ClockTime wakeTime,
    required ClockTime bedtime,
    required bool isNightSchedule,
    required double dinnerCutoffHours,
    ClockTime? breakfastTime,
    ClockTime? lunchTime,
    ClockTime? afternoonSnackTime,
    ClockTime? dinnerTime,
  }) {
    final items = <MealRecommendation>[];

    if (isNightSchedule) {
      final meal1 = wakeTime.addMinutes(45);
      final meal2 = wakeTime.addMinutes(5 * 60 + 30);
      final lateSnack = wakeTime.addMinutes(9 * 60);
      final beforeSleepMin = dinnerCutoffHours > 3.0
          ? (dinnerCutoffHours * 60).round()
          : 150;
      final meal3 = bedtime.subtractMinutes(beforeSleepMin);

      items.addAll([
        MealRecommendation(
          hour: meal1.hour,
          minute: meal1.minute,
          title: 'Bữa 1 – Khởi đầu ca làm việc',
          foodAdvice: _catalogAdviceForSlot(profile, MealSlot.breakfast),
        ),
        MealRecommendation(
          hour: meal2.hour,
          minute: meal2.minute,
          title: 'Bữa 2 – Bữa chính giữa ca đêm',
          foodAdvice: _catalogAdviceForSlot(profile, MealSlot.lunch),
        ),
        MealRecommendation(
          hour: lateSnack.hour,
          minute: lateSnack.minute,
          title: profile.goal == FitnessGoal.gainWeight
              ? 'Bữa phụ rạng sáng tăng năng lượng'
              : 'Bữa phụ rạng sáng (Dưới 200 kcal)',
          foodAdvice: _catalogAdviceForSlot(profile, MealSlot.snack),
        ),
        MealRecommendation(
          hour: meal3.hour,
          minute: meal3.minute,
          title: 'Bữa 3 – Bữa nhẹ trước khi ngủ ban ngày',
          foodAdvice: _catalogAdviceForSlot(profile, MealSlot.dinner),
        ),
      ]);

      if (profile.goal == FitnessGoal.loseWeight ||
          profile.condition == HealthCondition.bloodSugar) {
        final walkTime = meal3.addMinutes(30);
        items.add(
          MealRecommendation(
            hour: walkTime.hour,
            minute: walkTime.minute,
            title: 'Đi bộ nhẹ 10–15 phút sau bữa cuối ca',
            foodAdvice:
                'Vận động nhẹ giúp ổn định đường huyết trước khi về nghỉ.',
            category: ReminderCategory.hydration,
          ),
        );
      }
    } else {
      final breakfast = breakfastTime ?? wakeTime.addMinutes(30);
      final isSenior = profile.condition == HealthCondition.seniorCardio ||
          profile.age >= 60;
      final lunch = lunchTime ??
          (isSenior ? const ClockTime(11, 30) : const ClockTime(12, 0));
      var dinner = dinnerTime ??
          (isSenior ? const ClockTime(17, 45) : const ClockTime(18, 30));

      // Khi người dùng không truyền giờ ăn tối cụ thể, tự căn lề theo dinnerStop.
      if (dinnerTime == null) {
        final dinnerStop =
            bedtime.subtractMinutes((dinnerCutoffHours * 60).round());
        if (SleepPlanner.isDinnerAfterCutoff(
          wakeTime: wakeTime,
          dinnerTime: dinner,
          dinnerStop: dinnerStop,
        )) {
          dinner = dinnerStop;
        }
      }

      items.add(
        MealRecommendation(
          hour: breakfast.hour,
          minute: breakfast.minute,
          title: 'Bữa sáng cân bằng',
          foodAdvice: _catalogAdviceForSlot(profile, MealSlot.breakfast),
        ),
      );

      if (profile.condition == HealthCondition.stomachReflux) {
        items.add(
          MealRecommendation(
            hour: 10,
            minute: 0,
            title: 'Bữa phụ sáng dịu dạ dày',
            foodAdvice: _catalogAdviceForSlot(
              profile,
              MealSlot.snack,
              variantIndex: 1,
            ),
          ),
        );
      } else if (profile.goal == FitnessGoal.gainWeight) {
        items.add(
          MealRecommendation(
            hour: 9,
            minute: 30,
            title: 'Bữa phụ sáng tăng năng lượng',
            foodAdvice: _catalogAdviceForSlot(
              profile,
              MealSlot.snack,
              variantIndex: 1,
            ),
          ),
        );
      }

      items.add(
        MealRecommendation(
          hour: lunch.hour,
          minute: lunch.minute,
          title: 'Bữa trưa chuẩn đĩa ăn',
          foodAdvice: _catalogAdviceForSlot(profile, MealSlot.lunch),
        ),
      );

      if (profile.condition == HealthCondition.stomachReflux) {
        final snack = afternoonSnackTime ?? const ClockTime(15, 30);
        items.add(
          MealRecommendation(
            hour: snack.hour,
            minute: snack.minute,
            title: 'Bữa phụ chiều trung hòa axit',
            foodAdvice: _catalogAdviceForSlot(profile, MealSlot.snack),
          ),
        );
      } else if (profile.goal == FitnessGoal.gainWeight) {
        final snack = afternoonSnackTime ?? const ClockTime(15, 30);
        items.add(
          MealRecommendation(
            hour: snack.hour,
            minute: snack.minute,
            title: 'Bữa phụ chiều giàu dinh dưỡng',
            foodAdvice: _catalogAdviceForSlot(profile, MealSlot.snack),
          ),
        );
      } else {
        final snack = afternoonSnackTime ?? const ClockTime(16, 0);
        items.add(
          MealRecommendation(
            hour: snack.hour,
            minute: snack.minute,
            title: 'Bữa phụ chiều nhẹ',
            foodAdvice: _catalogAdviceForSlot(profile, MealSlot.snack),
          ),
        );
      }

      items.add(
        MealRecommendation(
          hour: dinner.hour,
          minute: dinner.minute,
          title: 'Bữa tối nhẹ bụng',
          foodAdvice: _catalogAdviceForSlot(profile, MealSlot.dinner),
        ),
      );

      if (profile.goal == FitnessGoal.loseWeight ||
          profile.condition == HealthCondition.bloodSugar) {
        final walkTime = dinner.addMinutes(30);
        items.add(
          MealRecommendation(
            hour: walkTime.hour,
            minute: walkTime.minute,
            title: 'Đi bộ nhẹ 10–15 phút sau ăn tối',
            foodAdvice:
                'Vận động nhẹ giúp ổn định đường huyết sau ăn và hỗ trợ tiêu hóa.',
            category: ReminderCategory.hydration,
          ),
        );
      }
    }

    if (profile.isGymGoer) {
      final workoutTime = ClockTime(profile.workoutHour, profile.workoutMinute);
      final preWorkout = workoutTime.subtractMinutes(75);
      final postWorkout = workoutTime.addMinutes(75);

      items.addAll([
        MealRecommendation(
          hour: preWorkout.hour,
          minute: preWorkout.minute,
          title: 'Bữa phụ trước tập (Pre-workout)',
          foodAdvice: _catalogAdviceForSlot(profile, MealSlot.preWorkout),
        ),
        MealRecommendation(
          hour: postWorkout.hour,
          minute: postWorkout.minute,
          title: 'Bổ sung Đạm & Nước sau tập (Post-workout)',
          foodAdvice: _catalogAdviceForSlot(profile, MealSlot.postWorkout),
        ),
      ]);
    }

    return items;
  }
}
