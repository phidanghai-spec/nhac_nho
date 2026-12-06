// Unit test cho AdaptiveFoodCatalog (Ma trận thực phẩm 4 chiều & đổi món).

import 'package:flutter_test/flutter_test.dart';
import 'package:nhac_nho/domain/entities/body_profile.dart';
import 'package:nhac_nho/domain/logic/adaptive_food_catalog.dart';

void main() {
  group('AdaptiveFoodCatalog', () {
    test('đổi món khác nhau qua variantIndex và xoay vòng mượt', () {
      const profile = BodyProfile(
        dietType: DietType.omnivore,
        dailyFocusMode: DailyFocusMode.brainFocus,
      );

      final v0 = AdaptiveFoodCatalog.swapMealOption(
        slot: MealSlot.breakfast,
        profile: profile,
        variantIndex: 0,
      );
      final v1 = AdaptiveFoodCatalog.swapMealOption(
        slot: MealSlot.breakfast,
        profile: profile,
        variantIndex: 1,
      );
      final vWrap = AdaptiveFoodCatalog.swapMealOption(
        slot: MealSlot.breakfast,
        profile: profile,
        variantIndex: v0.totalVariants,
      );

      expect(v0.foodItems, isNotEmpty);
      expect(v1.foodItems, isNot(equals(v0.foodItems)));
      expect(vWrap.foodItems, equals(v0.foodItems));
    });

    test('chế độ leanAntiBloat ưu tiên món ít muối, chống tích nước', () {
      const profile = BodyProfile(
        dietType: DietType.omnivore,
        dailyFocusMode: DailyFocusMode.leanAntiBloat,
      );

      final lunch = AdaptiveFoodCatalog.swapMealOption(
        slot: MealSlot.lunch,
        profile: profile,
      );

      expect(lunch.advice.toLowerCase(), contains('dầu mỡ'));
      expect(lunch.foodItems.join(' '), contains('Ức gà'));
    });

    test('thuần chay (vegan) luôn dùng thực phẩm thực vật và nhắc Vitamin C ở bữa chính', () {
      const profile = BodyProfile(
        dietType: DietType.vegan,
        dailyFocusMode: DailyFocusMode.brainFocus,
      );

      final lunch = AdaptiveFoodCatalog.swapMealOption(
        slot: MealSlot.lunch,
        profile: profile,
      );
      final joined = '${lunch.foodItems.join(' ')} ${lunch.advice}'.toLowerCase();

      expect(joined, contains('vitamin c'));
      expect(joined, isNot(RegExp(r'(^|\s)gà(\s|$)')));
      expect(joined, isNot(RegExp(r'(^|\s)cá(\s|$)')));
      expect(joined, isNot(RegExp(r'(^|\s)trứng(\s|$)')));
    });

    test('formatNote và parseFoodItemsFromNote bảo toàn danh sách chip món ăn', () {
      const profile = BodyProfile();
      final s = AdaptiveFoodCatalog.swapMealOption(
        slot: MealSlot.breakfast,
        profile: profile,
      );
      final note = AdaptiveFoodCatalog.formatNote(s);
      final parsed = AdaptiveFoodCatalog.parseFoodItemsFromNote(note);

      expect(parsed, equals(s.foodItems));
      expect(AdaptiveFoodCatalog.extractAdviceFromNote(note), equals(s.advice));
    });

    test('cả 5 DailyFocusMode tạo gợi ý món ăn khác nhau cho omnivore, vegetarian và vegan', () {
      for (final diet in DietType.values) {
        final lunchMenus = <String>{};
        for (final mode in DailyFocusMode.values) {
          final suggestion = AdaptiveFoodCatalog.swapMealOption(
            slot: MealSlot.lunch,
            profile: BodyProfile(
              dietType: diet,
              dailyFocusMode: mode,
            ),
          );
          expect(suggestion.foodItems, isNotEmpty);
          lunchMenus.add(suggestion.foodItems.join(' | '));
        }
        expect(
          lunchMenus.length,
          DailyFocusMode.values.length,
          reason: 'Chế độ ăn $diet cần có thực đơn trưa riêng cho cả 5 DailyFocusMode',
        );
      }
    });

    test('customFoodDesire tiếng Việt ưu tiên món nước nóng, phở bún', () {
      const profile = BodyProfile(
        dietType: DietType.omnivore,
        dailyFocusMode: DailyFocusMode.brainFocus,
        customFoodDesire: 'thích món nước nóng, phở bún',
      );

      final breakfast = AdaptiveFoodCatalog.swapMealOption(
        slot: MealSlot.breakfast,
        profile: profile,
      );
      final joinedItems = breakfast.foodItems.join(' ').toLowerCase();

      expect(
        joinedItems.contains('phở') || joinedItems.contains('bún'),
        isTrue,
      );
      expect(breakfast.advice, contains('thích món nước nóng, phở bún'));
    });

    test('foodAllergies lọc bỏ nguyên liệu dị ứng (tôm) và thay thế an toàn', () {
      const profile = BodyProfile(
        dietType: DietType.omnivore,
        dailyFocusMode: DailyFocusMode.brainFocus,
        customFoodDesire: 'thích hải sản tôm cá',
        foodAllergies: 'tôm',
      );

      final lunch = AdaptiveFoodCatalog.swapMealOption(
        slot: MealSlot.lunch,
        profile: profile,
      );
      final joinedItems = lunch.foodItems.join(' ').toLowerCase();

      expect(joinedItems, isNot(contains('tôm')));
      expect(lunch.advice, contains('Đã lọc thành phần dị ứng'));
    });
  });
}
