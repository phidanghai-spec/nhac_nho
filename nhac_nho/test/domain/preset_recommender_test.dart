// Unit test cho PresetRecommender và LocalPasswordHasher / UserAccount.

import 'package:flutter_test/flutter_test.dart';
import 'package:nhac_nho/domain/entities/body_profile.dart';
import 'package:nhac_nho/domain/entities/preset_profile.dart';
import 'package:nhac_nho/domain/entities/reminder.dart';
import 'package:nhac_nho/domain/entities/user_account.dart';
import 'package:nhac_nho/domain/entities/user_settings.dart';
import 'package:nhac_nho/domain/logic/preset_recommender.dart';

void main() {
  group('UserAccount & LocalPasswordHasher', () {
    test('LocalPasswordHasher tất định, đổi salt đổi hash và verify chính xác', () {
      final salt1 = LocalPasswordHasher.generateSalt('seed_a');
      final salt2 = LocalPasswordHasher.generateSalt('seed_b');

      expect(salt1.length, 32);
      expect(salt1, isNot(salt2));

      final h1 = LocalPasswordHasher.hash('MatKhau123', salt1);
      final h2 = LocalPasswordHasher.hash('MatKhau123', salt1);
      final h3 = LocalPasswordHasher.hash('MatKhau123', salt2);

      expect(h1.length, 64);
      expect(h1, h2);
      expect(h1, isNot(h3));
      expect(LocalPasswordHasher.verify('MatKhau123', salt1, h1), isTrue);
      expect(LocalPasswordHasher.verify('SaiMatKhau', salt1, h1), isFalse);
    });

    test('UserAccount toMap/fromMap và copyWith giữ nguyên đầy đủ trường', () {
      const original = UserAccount(
        id: 'acc_1',
        displayName: 'Nguyễn Minh',
        identifier: 'minh.nguyen',
        passwordHash: 'abc123',
        salt: 'salt123',
        personaMode: ExperiencePersona.seniorEasy,
        jobTitle: 'Kỹ sư phần mềm',
        hasCompletedProfileSetup: true,
        createdAt: '2026-12-05T07:00:00.000Z',
      );

      final roundTrip = UserAccount.fromMap(original.toMap());
      expect(roundTrip, original);
      expect(roundTrip.hashCode, original.hashCode);

      final cleared = original.copyWith(clearJobTitle: true);
      expect(cleared.jobTitle, isNull);
    });
  });

  group('PresetRecommender.recommend', () {
    test('ưu tiên kidsPrimary cho trẻ <= 11 tuổi và kidsTeen cho 12..15 tuổi', () {
      final primary = PresetRecommender.recommend(
        jobKey: 'office_coder',
        profile: const BodyProfile(age: 9, heightCm: 135, weightKg: 32),
        settings: const UserSettings(
          wakeTime: '06:30',
          personaMode: ExperiencePersona.kidsFun,
        ),
      );
      expect(primary.recommendedPresetId, PresetId.kidsPrimary);

      final teen = PresetRecommender.recommend(
        jobKey: 'student',
        profile: const BodyProfile(age: 14, heightCm: 160, weightKg: 48),
        settings: const UserSettings(wakeTime: '06:00'),
      );
      expect(teen.recommendedPresetId, PresetId.kidsTeen);
    });

    test('ưu tiên seniorHealth khi tuổi >= 60 hoặc persona == seniorEasy', () {
      final byAge = PresetRecommender.recommend(
        jobKey: 'freelancer',
        profile: const BodyProfile(age: 65, heightCm: 162, weightKg: 58),
        settings: const UserSettings(wakeTime: '05:30'),
      );
      expect(byAge.recommendedPresetId, PresetId.seniorHealth);

      final byPersona = PresetRecommender.recommend(
        jobKey: 'office_coder',
        profile: const BodyProfile(age: 45, heightCm: 165, weightKg: 62),
        settings: const UserSettings(
          wakeTime: '06:00',
          personaMode: ExperiencePersona.seniorEasy,
        ),
      );
      expect(byPersona.recommendedPresetId, PresetId.seniorHealth);
    });

    test('ánh xạ đúng các jobKey người trưởng thành và tạo lý do đầy đủ thông tin', () {
      final cases = <String, PresetId>{
        'office_coder': PresetId.officeCoder,
        'student': PresetId.student,
        'freelancer': PresetId.freelancer,
        'model_aesthetic': PresetId.modelAesthetic,
        'homemaker_parent': PresetId.homemakerParent,
        'active_worker': PresetId.activeWorker,
        'senior_health': PresetId.seniorHealth,
      };

      const profile = BodyProfile(
        age: 27,
        heightCm: 170,
        weightKg: 64,
        activityLevel: ActivityLevel.moderate,
      );
      const settings = UserSettings(wakeTime: '06:45', sleepHours: 8.0);

      for (final entry in cases.entries) {
        final result = PresetRecommender.recommend(
          jobKey: entry.key,
          profile: profile,
          settings: settings,
        );
        expect(result.recommendedPresetId, entry.value);
        expect(result.estimatedBedtime, '22:30');
        expect(result.dailyWaterMl, greaterThan(2000));
        expect(result.targetCalories, greaterThan(1500));
        expect(result.reason, contains(entry.value.displayName));
        expect(result.reason, contains('06:45'));
        expect(result.reason, contains(result.bmiCategory));
        expect(result.reason, contains('${result.dailyWaterMl}ml'));
      }
    });
  });

  group('PresetRecommender.buildPersonalizedPresetReminders', () {
    test('giữ đúng giờ thức, giờ ăn, chu kỳ nước và giờ ngủ người dùng đã nhập', () {
      const customSettings = UserSettings(
        selectedPreset: 'office_coder',
        wakeTime: '07:15',
        sleepHours: 8.0,
        fallAsleepBufferMin: 15,
        breakfastTime: '07:45',
        lunchTime: '12:30',
        afternoonSnackTime: '16:15',
        dinnerTime: '19:00',
        waterIntervalMin: 75,
        windDownMin: 45,
      );
      const profile = BodyProfile(
        age: 28,
        heightCm: 172,
        weightKg: 68,
        isGymGoer: true,
        workoutHour: 17,
        workoutMinute: 30,
      );

      final reminders = PresetRecommender.buildPersonalizedPresetReminders(
        presetId: PresetId.officeCoder,
        userSettings: customSettings,
        profile: profile,
        createdAt: '2026-12-05T07:00:00.000Z',
      );

      final breakfast = reminders.firstWhere(
        (r) =>
            r.category == ReminderCategory.meal &&
            r.title.toLowerCase().contains('bữa sáng'),
      );
      expect(breakfast.hour, 7);
      expect(breakfast.minute, 45);

      final lunch = reminders.firstWhere(
        (r) =>
            r.category == ReminderCategory.meal &&
            r.title.toLowerCase().contains('bữa trưa'),
      );
      expect(lunch.hour, 12);
      expect(lunch.minute, 30);

      final snack = reminders.firstWhere(
        (r) =>
            r.category == ReminderCategory.meal &&
            r.title.toLowerCase().contains('bữa phụ chiều'),
      );
      expect(snack.hour, 16);
      expect(snack.minute, 15);

      final dinner = reminders.firstWhere(
        (r) =>
            r.category == ReminderCategory.meal &&
            r.title.toLowerCase().contains('bữa tối'),
      );
      expect(dinner.hour, 19);
      expect(dinner.minute, 0);

      final waterInterval = reminders.firstWhere(
        (r) =>
            r.category == ReminderCategory.hydration &&
            r.repeat == RepeatType.interval,
      );
      expect(waterInterval.intervalMinutes, 75);

      // Wake 07:15, sleep 8.0h + 15m buffer -> bedtime 23:00
      final bedtime = reminders.firstWhere(
        (r) =>
            r.category == ReminderCategory.sleep &&
            r.title.toLowerCase().contains('đi ngủ đúng giờ'),
      );
      expect(bedtime.hour, 23);
      expect(bedtime.minute, 0);

      // Giữ nguyên task đặc trưng của preset officeCoder
      expect(
        reminders.any((r) => r.title.contains('Deep Work')),
        isTrue,
      );

      // Có thêm nhắc dinh dưỡng tập gym từ BodyProfile
      expect(
        reminders.any((r) => r.title.contains('Pre-workout')),
        isTrue,
      );
      expect(
        reminders.any((r) => r.title.contains('Post-workout')),
        isTrue,
      );
    });
  });
}
