// Kho thực phẩm Việt Nam đa chiều (Thể trạng/Bệnh lý + Chế độ ăn + Nhịp ngày + Mong muốn & Dị ứng).

import '../entities/body_profile.dart';

enum MealSlot {
  breakfast('Bữa sáng'),
  lunch('Bữa trưa'),
  snack('Bữa phụ'),
  dinner('Bữa tối'),
  preWorkout('Trước tập'),
  postWorkout('Sau tập');

  const MealSlot(this.displayName);
  final String displayName;
}

class MealSuggestion {
  const MealSuggestion({
    required this.slot,
    required this.foodItems,
    required this.advice,
    required this.variantIndex,
    required this.totalVariants,
    this.estimatedCalories = 400,
    this.macroSummary = '~400 kcal · Cân bằng dinh dưỡng',
  });

  final MealSlot slot;
  final List<String> foodItems;
  final String advice;
  final int variantIndex;
  final int totalVariants;
  final int estimatedCalories;
  final String macroSummary;
}

class _MealVariant {
  const _MealVariant(
    this.items,
    this.advice,
    this.estimatedCalories,
    this.macroTag,
  );

  final List<String> items;
  final String advice;
  final int estimatedCalories;
  final String macroTag;

  String get macroSummary => '~$estimatedCalories kcal · $macroTag';
}

class _DesireFlags {
  const _DesireFlags({
    required this.rawText,
    required this.wantsSoupBroth,
    required this.wantsHomeRice,
    required this.wantsSeafood,
    required this.wantsChickenBeef,
    required this.wantsLowCarb,
    required this.wantsFruitSmoothie,
  });

  final String rawText;
  final bool wantsSoupBroth;
  final bool wantsHomeRice;
  final bool wantsSeafood;
  final bool wantsChickenBeef;
  final bool wantsLowCarb;
  final bool wantsFruitSmoothie;

  bool get hasCustomText => rawText.isNotEmpty;
}

class AdaptiveFoodCatalog {
  const AdaptiveFoodCatalog._();

  static const String _itemsPrefix = 'Món gợi ý: ';

  static MealSuggestion swapMealOption({
    required MealSlot slot,
    required BodyProfile profile,
    DailyFocusMode? focusMode,
    int variantIndex = 0,
  }) {
    final effectiveFocus = _resolveEffectiveFocus(
      profile: profile,
      requested: focusMode ?? profile.dailyFocusMode,
    );

    final basePool = _selectPool(
      slot: slot,
      dietType: profile.dietType,
      focusMode: effectiveFocus,
      goal: profile.goal,
      condition: profile.condition,
    );

    final desires = _parseDesireFlags(profile);
    final desirePool = desires.hasCustomText
        ? _buildDesireVariants(slot: slot, dietType: profile.dietType, desires: desires)
        : const <_MealVariant>[];

    final combinedPool = [...desirePool, ...basePool];
    final normalizedIndex =
        ((variantIndex % combinedPool.length) + combinedPool.length) %
            combinedPool.length;
    final chosen = combinedPool[normalizedIndex];

    var personalizedItems = List<String>.from(chosen.items);
    var estimatedKcal = chosen.estimatedCalories;
    var macroSummary = chosen.macroSummary;

    if (desires.wantsLowCarb) {
      personalizedItems = _applyLowCarbSwap(personalizedItems, profile.dietType);
      estimatedKcal = (estimatedKcal - 50).clamp(150, 900);
      macroSummary = '~$estimatedKcal kcal · Ít tinh bột · Giàu xơ & đạm';
    }

    if (desires.wantsFruitSmoothie &&
        (slot == MealSlot.breakfast || slot == MealSlot.snack)) {
      personalizedItems = _enrichWithFruitOrYogurt(
        personalizedItems,
        profile.dietType,
      );
    }

    final excludedTerms = _parseExcludedAllergens(profile.foodAllergies);
    var substitutedAnyAllergen = false;
    if (excludedTerms.isNotEmpty) {
      final filteredResult = _filterAndSubstituteAllergens(
        items: personalizedItems,
        excludedTerms: excludedTerms,
        dietType: profile.dietType,
        slot: slot,
      );
      personalizedItems = filteredResult.$1;
      substitutedAnyAllergen = filteredResult.$2;
    }

    final conditionSuffix = _buildConditionSuffix(profile, slot);
    final adviceParts = <String>[
      '$macroSummary — ${chosen.advice}',
      if (conditionSuffix.isNotEmpty) conditionSuffix,
      if (substitutedAnyAllergen)
        'Đã lọc thành phần dị ứng/kiêng và thay bằng nguyên liệu an toàn.',
    ];

    var finalAdvice = adviceParts.join(' ');
    if (desires.hasCustomText) {
      final desireSummary = _describeAppliedDesires(desires, profile.dietType);
      finalAdvice =
          '$finalAdvice\nTheo mong muốn của bạn ("${desires.rawText}"): $desireSummary';
    }

    return MealSuggestion(
      slot: slot,
      foodItems: personalizedItems,
      advice: finalAdvice,
      variantIndex: normalizedIndex,
      totalVariants: combinedPool.length,
      estimatedCalories: estimatedKcal,
      macroSummary: macroSummary,
    );
  }

  static String formatNote(MealSuggestion suggestion) {
    final chipsLine = '$_itemsPrefix${suggestion.foodItems.join(' · ')}';
    return '$chipsLine\n${suggestion.advice}';
  }

  static List<String> parseFoodItemsFromNote(String? note) {
    if (note == null || note.isEmpty) return const [];
    final lines = note.split('\n');
    for (final line in lines) {
      if (line.startsWith(_itemsPrefix)) {
        return line
            .substring(_itemsPrefix.length)
            .split(' · ')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }
    return const [];
  }

  static String extractAdviceFromNote(String? note) {
    if (note == null || note.isEmpty) return '';
    final lines = note.split('\n');
    final rest = lines.where((l) => !l.startsWith(_itemsPrefix)).toList();
    return rest.join('\n').trim();
  }

  static MealSlot inferSlotFromTitle(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('pre-workout') || lower.contains('trước tập')) {
      return MealSlot.preWorkout;
    }
    if (lower.contains('post-workout') || lower.contains('sau tập')) {
      return MealSlot.postWorkout;
    }
    if (lower.contains('sáng') && !lower.contains('bữa phụ') ||
        lower.contains('bữa 1')) {
      return MealSlot.breakfast;
    }
    if (lower.contains('trưa') || lower.contains('bữa 2')) {
      return MealSlot.lunch;
    }
    if (lower.contains('tối') || lower.contains('bữa 3')) {
      return MealSlot.dinner;
    }
    return MealSlot.snack;
  }

  /// Luôn tôn trọng `requested` focus mode để mọi chip DailyFocusMode đều thay đổi món ăn thực tế;
  /// các lưu ý bệnh lý / tuổi tác được đính kèm nhẹ nhàng qua [_buildConditionSuffix].
  static DailyFocusMode _resolveEffectiveFocus({
    required BodyProfile profile,
    required DailyFocusMode requested,
  }) {
    return requested;
  }

  static String _buildConditionSuffix(BodyProfile profile, MealSlot slot) {
    final parts = <String>[];
    if ((profile.goal == FitnessGoal.loseWeight ||
            profile.condition == HealthCondition.bloodSugar) &&
        (slot == MealSlot.lunch || slot == MealSlot.dinner)) {
      parts.add(
        'Quy tắc ăn ngược: Ưu tiên ăn rau xanh trước rồi mới đến đạm và tinh bột chậm.',
      );
    }
    if (profile.dietType == DietType.vegan &&
        (slot == MealSlot.lunch || slot == MealSlot.dinner)) {
      parts.add(
        'Kèm rau quả giàu Vitamin C (ớt chuông, ổi, cam) để hấp thu sắt tốt hơn.',
      );
    }
    if (profile.condition == HealthCondition.stomachReflux) {
      if (slot == MealSlot.breakfast) {
        parts.add(
          'Ưu tiên đồ ấm mềm trong 30–45p sau khi thức; ăn chậm, nhai kỹ, tránh đồ chua cay và cà phê lúc bụng đói.',
        );
      } else {
        parts.add(
          'Ưu tiên món ấm mềm, ăn chậm, nhai kỹ, tránh đồ chua cay hoặc quá lạnh.',
        );
      }
    }
    if (profile.condition == HealthCondition.seniorCardio ||
        profile.age >= 60) {
      if (slot == MealSlot.dinner) {
        parts.add(
          'Ăn nhạt, giảm muối và dầu mỡ; hạn chế uống nhiều nước sau 19:30 để tránh tiểu đêm.',
        );
      } else {
        parts.add(
          'Ăn nhạt, giảm muối và ưu tiên món mềm ấm thân thiện tim mạch.',
        );
      }
    }
    return parts.join(' ');
  }

  static _DesireFlags _parseDesireFlags(BodyProfile profile) {
    final trimmed = profile.customFoodDesire.trim();
    if (trimmed.isEmpty) {
      return const _DesireFlags(
        rawText: '',
        wantsSoupBroth: false,
        wantsHomeRice: false,
        wantsSeafood: false,
        wantsChickenBeef: false,
        wantsLowCarb: false,
        wantsFruitSmoothie: false,
      );
    }

    final lower = trimmed.toLowerCase();
    final isOmnivore = profile.dietType == DietType.omnivore;

    final hasSoup = _containsAny(lower, const [
      'nước',
      'bún',
      'phở',
      'miến',
      'hủ tiếu',
      'canh',
      'cháo',
      'súp',
      'ấm',
      'nóng',
    ]);

    final explicitlyNoRice = _containsAny(lower, const [
      'không cơm',
      'bỏ cơm',
      'ít cơm',
    ]);

    final hasHomeRice = !explicitlyNoRice &&
        _containsAny(lower, const [
          'cơm nhà',
          'cơm',
          'kho',
          'luộc',
        ]);

    final hasSeafood = isOmnivore &&
        (_containsAny(lower, const ['hải sản', 'tôm', 'mực']) ||
            _containsWord(lower, 'cá'));

    final hasChickenBeef = isOmnivore &&
        (_containsAny(lower, const ['ức gà']) ||
            _containsWord(lower, 'gà') ||
            _containsWord(lower, 'bò'));

    final hasStrictLowCarb = _containsAny(lower, const [
      'ít tinh bột',
      'không cơm',
      'salad',
      'low carb',
      'low-carb',
      'keto',
    ]);
    final hasVegForward =
        _containsWord(lower, 'rau') && !hasHomeRice && !hasSoup;

    final hasFruitSmoothie = _containsAny(lower, const [
      'trái cây',
      'sinh tố',
      'sữa chua',
      'hạt',
    ]);

    return _DesireFlags(
      rawText: trimmed,
      wantsSoupBroth: hasSoup,
      wantsHomeRice: hasHomeRice,
      wantsSeafood: hasSeafood,
      wantsChickenBeef: hasChickenBeef,
      wantsLowCarb: hasStrictLowCarb || hasVegForward,
      wantsFruitSmoothie: hasFruitSmoothie,
    );
  }

  static List<_MealVariant> _buildDesireVariants({
    required MealSlot slot,
    required DietType dietType,
    required _DesireFlags desires,
  }) {
    final variants = <_MealVariant>[];

    if (desires.wantsSoupBroth) {
      variants.add(
        switch ((dietType, slot)) {
          (DietType.omnivore, MealSlot.breakfast) => desires.wantsSeafood
              ? const _MealVariant(
                  ['🍜 Bún cá / Hải sản nước trong ấm', '🥬 Rau cần & thì là'],
                  'Nước dùng thanh ngọt ít béo, ấm bụng buổi sáng.',
                  390,
                  'Đạm biển dễ tiêu · Ấm bụng',
                )
              : const _MealVariant(
                  ['🍜 Phở / Bún nạc nước trong nóng ấm', '🥚 1 Trứng chần', '🥬 Giá & rau thơm'],
                  'Món nước ấm nóng dễ nuốt, khởi động tiêu hóa nhẹ nhàng.',
                  410,
                  'Tinh bột vừa · Đạm ấm',
                ),
          (DietType.omnivore, MealSlot.lunch) => desires.wantsSeafood
              ? const _MealVariant(
                  ['🍜 Hủ tiếu / Bún hải sản cá tôm ít dầu', '🥬 Rau trụng mềm'],
                  'Món nước hải sản thanh đạm, không ngấy mỡ buổi trưa.',
                  460,
                  'Giàu đạm biển · Ít béo',
                )
              : const _MealVariant(
                  ['🍜 Bún / Miến gà xé phay nước ấm', '🍄 Nấm hương', '🥬 Rau xanh'],
                  'Món nước thanh nhẹ giúp tỉnh táo không nặng bụng chiều.',
                  450,
                  'Đạm nạc · Thanh nhiệt',
                ),
          (DietType.omnivore, MealSlot.dinner) => desires.wantsSeafood
              ? const _MealVariant(
                  ['🍲 Cháo / Súp cá hồi nấm ấm', '🥬 Cải xanh thái nhỏ'],
                  'Món súp/cháo hải sản ấm mềm giúp nhẹ dạ dày buổi tối.',
                  360,
                  'Omega-3 · Nhẹ bụng tối',
                )
              : const _MealVariant(
                  ['🍲 Miến / Súp ức gà nấm hương ấm', '🥬 Canh rau cải mềm'],
                  'Ấm bụng, ít dầu mỡ, hỗ trợ ngủ ngon không đầy hơi.',
                  350,
                  'Ít calo · Dễ tiêu hóa',
                ),
          (DietType.omnivore, _) => const _MealVariant(
              ['🍲 Súp gà ngô non chén nhỏ ấm', '🥚 1 Trứng cút / Trứng mềm'],
              'Bữa phụ ấm bụng, giữ năng lượng êm dịu.',
              190,
              'Ấm nhẹ · Bổ sung đạm',
            ),
          (DietType.vegetarian, MealSlot.breakfast) => const _MealVariant(
              ['🍜 Bún / Phở chay nấm hương nước ấm', '🧈 Đậu phụ non', '🥚 1 Trứng chần'],
              'Nước dùng rau củ ngọt thanh, ấm dạ dày đầu ngày.',
              380,
              'Đạm chay + trứng · Ấm bụng',
            ),
          (DietType.vegetarian, MealSlot.lunch) => const _MealVariant(
              ['🍜 Miến / Hủ tiếu chay thập cẩm ấm', '🧈 Đậu phụ áp chảo', '🥬 Rau trụng'],
              'Món nước chay cân bằng đạm và chất xơ buổi trưa.',
              430,
              'Thanh đạm · No vừa',
            ),
          (DietType.vegetarian, MealSlot.dinner) => const _MealVariant(
              ['🍲 Cháo hạt sen nấm đông cô ấm', '🥚 Trứng hấp mềm'],
              'Món ấm dịu nhẹ giúp thư giãn và dễ ngủ.',
              330,
              'Nhẹ bụng · Hỗ trợ giấc ngủ',
            ),
          (DietType.vegetarian, _) => const _MealVariant(
              ['🍲 Súp bí đỏ sữa tươi ấm', '🌰 Hạt điều rang'],
              'Bữa phụ ấm mềm giàu dinh dưỡng.',
              200,
              'Ấm êm · Chất béo tốt',
            ),
          (DietType.vegan, MealSlot.breakfast) => const _MealVariant(
              ['🍜 Phở / Bún chay nước rau củ ấm', '🧈 Đậu phụ non', '🍄 Nấm hương'],
              'Nước dùng củ quả tự nhiên ấm nóng, thuần thực vật.',
              360,
              'Thuần chay · Ấm dạ dày',
            ),
          (DietType.vegan, MealSlot.lunch) => const _MealVariant(
              ['🍜 Bún / Miến nấm bào ngư đậu phụ ấm', '🥬 Cải ngọt trụng', '🫑 Ớt chuông'],
              'Món nước thuần chay giàu đạm đậu nành và chất xơ.',
              420,
              'Đạm thực vật · Ít dầu mỡ',
            ),
          (DietType.vegan, MealSlot.dinner) => const _MealVariant(
              ['🍲 Súp đậu lăng bí đỏ ấm', '🥣 Canh rong biển đậu phụ non'],
              'Ấm mềm dễ tiêu, không gây đầy bụng ban đêm.',
              320,
              'Nhẹ bụng · Giàu khoáng',
            ),
          (DietType.vegan, _) => const _MealVariant(
              ['🍲 Cháo yến mạch sữa đậu nành ấm', '🌰 Hạt óc chó'],
              'Bữa phụ ấm nóng thuần thực vật.',
              195,
              'Năng lượng êm · Giàu xơ',
            ),
        },
      );
    }

    if (desires.wantsSeafood && !desires.wantsSoupBroth) {
      variants.add(
        switch (slot) {
          MealSlot.breakfast => const _MealVariant(
              ['🐟 Cháo cá phi lê gừng ấm', '🥬 Hành ngò & rau cải'],
              'Đạm hải sản dễ tiêu và giàu Omega-3 cho buổi sáng.',
              380,
              'Đạm biển sạch · Ít béo',
            ),
          MealSlot.lunch => const _MealVariant(
              ['🐟 Cá thu / Cá hồi áp chảo', '🦐 Tôm hấp sả', '🥦 Rau luộc & 🍚 Cơm gạo lứt'],
              'Thực đơn hải sản giàu đạm và Omega-3 giúp tỉnh táo buổi chiều.',
              490,
              'Đạm cao · Giàu Omega-3',
            ),
          MealSlot.dinner => const _MealVariant(
              ['🐟 Cá diêu hồng hấp gừng', '🦐 Tôm luộc', '🥣 Canh bí đao thanh mát'],
              'Hải sản hấp thanh đạm, ít dầu mỡ và nhẹ bụng buổi tối.',
              370,
              'Ít mỡ · Nhẹ bụng tối',
            ),
          _ => const _MealVariant(
              ['🥗 Salad cá ngừ ngâm nước khoáng', '🥒 Dưa leo & cà chua bi'],
              'Bữa phụ giàu đạm biển, ít calo.',
              210,
              'Đạm tinh · Ít tinh bột',
            ),
        },
      );
    }

    if (desires.wantsChickenBeef && !desires.wantsSoupBroth) {
      variants.add(
        switch (slot) {
          MealSlot.breakfast => const _MealVariant(
              ['🥩 Bánh mì nguyên cám bò áp chảo', '🥚 1 Trứng ốp', '🥒 Dưa leo'],
              'Bổ sung sắt và đạm nạc giữ sức bền suốt buổi sáng.',
              440,
              'Đạm cao · Bền sức',
            ),
          MealSlot.lunch => const _MealVariant(
              ['🍗 150g Ức gà áp chảo thảo mộc', '🥩 Bò lúc lắc ít dầu', '🥦 Bông cải & 🍚 Cơm lứt'],
              'Đạm nạc từ ức gà và thịt bò giúp duy trì cơ bắp tối ưu.',
              520,
              'Giàu đạm nạc · Phục hồi cơ',
            ),
          MealSlot.dinner => const _MealVariant(
              ['🍗 Ức gà hấp nấm hương', '🥬 Canh cải xanh thịt bò băm', '🍠 1/2 Khoai lang'],
              'Đạm nạc dễ tiêu hóa, không ngấy mỡ vào buổi tối.',
              390,
              'Đạm sạch · Ít tinh bột đêm',
            ),
          _ => const _MealVariant(
              ['🍗 Salad ức gà xé nhỏ', '🍏 Táo xanh'],
              'Bữa phụ giàu đạm nạc chống đói hiệu quả.',
              210,
              'Đạm cao · Ít đường',
            ),
        },
      );
    }

    if (desires.wantsHomeRice &&
        (slot == MealSlot.lunch || slot == MealSlot.dinner)) {
      variants.add(
        switch (dietType) {
          DietType.omnivore => slot == MealSlot.lunch
              ? const _MealVariant(
                  ['🐟 Cá kho tộ nhạt / Thịt luộc', '🥬 Rau muống luộc', '🥣 Canh cua mồng tơi', '🍚 Cơm nhà'],
                  'Mâm cơm nhà Việt Nam cân bằng đạm, rau xanh và canh ấm.',
                  510,
                  'Cơm nhà chuẩn 2:1:1',
                )
              : const _MealVariant(
                  ['🍗 Thịt nạc / Cá hấp', '🥬 Cải luộc chấm nhạt', '🥣 Canh bí đao', '🍚 Ít cơm mềm'],
                  'Cơm nhà buổi tối thanh đạm, ấm cúng và nhẹ bụng.',
                  410,
                  'Cơm nhà ít dầu mỡ',
                ),
          DietType.vegetarian => const _MealVariant(
              ['🧈 Đậu phụ kho nấm hương', '🥚 Trứng luộc dầm nhạt', '🥬 Rau củ luộc', '🍚 Cơm gạo lứt'],
              'Mâm cơm nhà chay trứng sữa đậm đà, đủ chất.',
              460,
              'Cơm nhà chay cân bằng',
            ),
          DietType.vegan => const _MealVariant(
              ['🍄 Nấm đông cô kho tiêu nhạt', '🧈 Đậu phụ luộc', '🥣 Canh rau ngót', '🍚 Cơm gạo lứt'],
              'Mâm cơm nhà thuần chay thanh lành, dễ nấu mỗi ngày.',
              440,
              'Cơm nhà thuần chay',
            ),
        },
      );
    }

    if (desires.wantsFruitSmoothie &&
        (slot == MealSlot.breakfast || slot == MealSlot.snack)) {
      variants.add(
        switch (dietType) {
          DietType.vegan => const _MealVariant(
              ['🍓 Sinh tố chuối quả mọng sữa hạt', '🌰 Hạt chia & hạnh nhân', '🥣 Yến mạch'],
              'Giàu chất chống oxy hóa, chất xơ và chất béo thực vật tốt.',
              310,
              'Giàu Vitamin & Omega-3 hạt',
            ),
          _ => const _MealVariant(
              ['🥛 Sữa chua Hy Lạp không đường', '🍓 Sinh tố bơ / Quả mọng', '🌰 Hạt óc chó & hạnh nhân'],
              'Tăng cường lợi khuẩn đường ruột, vitamin tươi và chất béo tốt.',
              320,
              'Giàu Probiotic & Hạt',
            ),
        },
      );
    }

    return variants;
  }

  static List<String> _applyLowCarbSwap(List<String> items, DietType dietType) {
    const heavyCarbKeywords = [
      'cơm',
      'bánh mì',
      'bún',
      'phở',
      'hủ tiếu',
      'mì',
      'xôi',
    ];
    final replacement = switch (dietType) {
      DietType.omnivore => '🥗 Salad rau xanh & nấm áp chảo',
      DietType.vegetarian => '🥗 Salad rau củ, nấm & trứng luộc',
      DietType.vegan => '🥗 Salad rau xanh, nấm hương & bơ lát',
    };

    var replaced = false;
    final out = <String>[];
    for (final item in items) {
      final lower = item.toLowerCase();
      if (heavyCarbKeywords.any((kw) => lower.contains(kw))) {
        if (!replaced) {
          out.add(replacement);
          replaced = true;
        }
      } else {
        out.add(item);
      }
    }
    if (!replaced && !out.any((e) => e.toLowerCase().contains('salad'))) {
      out.insert(0, replacement);
    }
    return out;
  }

  static List<String> _enrichWithFruitOrYogurt(
    List<String> items,
    DietType dietType,
  ) {
    final joined = items.join(' ').toLowerCase();
    final alreadyHas = _containsAny(joined, const [
      'trái cây',
      'sinh tố',
      'sữa chua',
      'quả mọng',
      'dâu',
      'táo',
      'ổi',
      'chuối',
    ]);
    if (alreadyHas) return items;

    final extra = dietType == DietType.vegan
        ? '🍓 Trái cây tươi & hạt chia'
        : '🥛 Sữa chua không đường & trái cây tươi';
    return [...items, extra];
  }

  static String _describeAppliedDesires(_DesireFlags desires, DietType dietType) {
    final notes = <String>[];
    if (desires.wantsSoupBroth) {
      notes.add('ưu tiên món nước/canh/súp ấm nóng dễ tiêu');
    }
    if (desires.wantsHomeRice) {
      notes.add('ưu tiên mâm cơm nhà cân bằng món luộc/kho nhạt');
    }
    if (desires.wantsSeafood && dietType == DietType.omnivore) {
      notes.add('tăng cường đạm cá & hải sản tươi');
    }
    if (desires.wantsChickenBeef && dietType == DietType.omnivore) {
      notes.add('ưu tiên đạm nạc từ ức gà/thịt bò');
    }
    if (desires.wantsLowCarb) {
      notes.add('giảm tinh bột nặng, tăng rau xanh & nấm');
    }
    if (desires.wantsFruitSmoothie) {
      notes.add('bổ sung trái cây, sữa chua/hạt giàu vitamin');
    }
    if (notes.isEmpty) {
      notes.add('đã tinh chỉnh thực đơn sát sở thích cá nhân và cân bằng dinh dưỡng');
    }
    return '${notes.join(', ')}.';
  }

  static Set<String> _parseExcludedAllergens(String rawAllergies) {
    final trimmed = rawAllergies.trim().toLowerCase();
    if (trimmed.isEmpty) return const {};

    final excluded = <String>{};
    final tokens = trimmed
        .split(RegExp(r'[,;/|\n]+'))
        .map((e) => e.trim())
        .where((e) => e.length >= 2)
        .toList();

    void addExpanded(String phrase) {
      if (phrase.contains('hải sản')) {
        excluded.addAll(['hải sản', 'tôm', 'cua', 'mực', 'ngao', 'hàu', 'cá']);
      }
      if (phrase.contains('đậu phộng') || _containsWord(phrase, 'lạc')) {
        excluded.addAll(['đậu phộng', 'lạc']);
      }
      if (phrase.contains('đậu nành')) {
        excluded.addAll(['đậu nành', 'đậu phụ', 'đậu hũ', 'tempeh']);
      }
      if (phrase.contains('sữa bò')) {
        excluded.addAll([
          'sữa bò',
          'sữa tươi',
          'sữa chua hy lạp',
          'sữa chua',
          'sữa ấm',
          'phô mai',
        ]);
      } else if (_containsWord(phrase, 'sữa') &&
          !phrase.contains('đậu nành') &&
          !phrase.contains('hạt') &&
          !phrase.contains('hạnh nhân')) {
        excluded.addAll(['sữa', 'phô mai']);
      }
      for (final kw in const [
        'tôm',
        'cua',
        'mực',
        'cá',
        'trứng',
        'bò',
        'gà',
        'heo',
        'lợn',
        'phô mai',
        'hạt điều',
        'óc chó',
        'hạnh nhân',
        'mè',
        'vừng',
        'bánh mì',
        'gluten',
      ]) {
        if (_containsWord(phrase, kw)) {
          excluded.add(kw);
        }
      }
    }

    addExpanded(trimmed);
    for (final token in tokens) {
      addExpanded(token);
      if (excluded.isEmpty || token.length >= 3) {
        // Giữ nguyên cụm từ tùy chỉnh người dùng nhập (ví dụ: "dứa", "cần tây").
        final cleaned = token
            .replaceAll(RegExp(r'^(dị ứng|kiêng|không ăn|ghét)\s+'), '')
            .trim();
        if (cleaned.length >= 2 &&
            cleaned != 'sữa bò' &&
            cleaned != 'hải sản') {
          excluded.add(cleaned);
        }
      }
    }

    return excluded;
  }

  static (List<String>, bool) _filterAndSubstituteAllergens({
    required List<String> items,
    required Set<String> excludedTerms,
    required DietType dietType,
    required MealSlot slot,
  }) {
    final fallbacks = _safeFallbackItems(dietType, slot);
    final result = <String>[];
    var changed = false;

    for (final item in items) {
      if (_itemMatchesAllergen(item, excludedTerms)) {
        changed = true;
        final replacement = fallbacks.firstWhere(
          (candidate) =>
              !_itemMatchesAllergen(candidate, excludedTerms) &&
              !result.contains(candidate) &&
              !items.contains(candidate),
          orElse: () => '🥬 Rau củ hấp thanh đạm',
        );
        if (!result.contains(replacement)) {
          result.add(replacement);
        }
      } else {
        result.add(item);
      }
    }

    if (result.isEmpty) {
      result.add('🥬 Rau củ & nấm hấp thanh đạm');
    }

    return (result, changed);
  }

  static bool _itemMatchesAllergen(String item, Set<String> excludedTerms) {
    final lower = item.toLowerCase();
    for (final term in excludedTerms) {
      if (term.length <= 3) {
        if (_containsWord(lower, term)) return true;
      } else {
        if (lower.contains(term)) return true;
      }
    }
    return false;
  }

  static List<String> _safeFallbackItems(DietType dietType, MealSlot slot) {
    if (slot == MealSlot.breakfast || slot == MealSlot.snack) {
      return switch (dietType) {
        DietType.omnivore => const [
          '🍠 Khoai lang hấp ấm',
          '🍌 1 Quả chuối chín',
          '🥣 Yến mạch nấu hạt chia',
          '🍏 1 Quả táo / ổi tươi',
          '🥑 Bơ lát tươi',
        ],
        DietType.vegetarian => const [
          '🥣 Yến mạch nấu hạt chia',
          '🍠 Khoai lang hấp ấm',
          '🍌 1 Quả chuối chín',
          '🍏 1 Quả táo / ổi tươi',
          '🥑 Bơ lát tươi',
        ],
        DietType.vegan => const [
          '🥣 Yến mạch nấu hạt chia',
          '🍠 Khoai lang hấp ấm',
          '🍌 1 Quả chuối chín',
          '🍏 1 Quả ổi / táo tươi',
          '🥑 Bơ lát tươi',
        ],
      };
    }

    return switch (dietType) {
      DietType.omnivore => const [
        '🍗 150g Ức gà hấp gừng',
        '🐟 Cá phi lê hấp gừng',
        '🥩 Thịt thăn nạc luộc mềm',
        '🍄 Nấm đông cô & bông cải hấp',
        '🍠 Khoai lang & rau xanh luộc',
        '🥣 Canh bí đỏ rau củ ấm',
      ],
      DietType.vegetarian => const [
        '🍄 Nấm hương & bông cải xanh hấp',
        '🫘 Đậu lăng hầm cà rốt mềm',
        '🧈 Đậu phụ non hấp gừng',
        '🍠 Khoai lang & rau cải luộc',
        '🥣 Canh bí đao thanh mát',
      ],
      DietType.vegan => const [
        '🫘 Đậu lăng hầm rau củ ấm',
        '🍄 Nấm đông cô hấp gừng',
        '🧈 Đậu phụ non hấp',
        '🍠 Khoai lang & bông cải luộc',
        '🥣 Canh rong biển rau củ',
      ],
    };
  }

  static bool _containsAny(String text, List<String> keywords) {
    for (final kw in keywords) {
      if (text.contains(kw)) return true;
    }
    return false;
  }

  static bool _containsWord(String text, String word) {
    final escaped = RegExp.escape(word);
    final pattern = RegExp(
      '(^|[\\s,.;:/()\\[\\]"\'·+-])$escaped(\$|(?=[\\s,.;:/()\\[\\]"\'·+-]))',
      unicode: true,
    );
    return pattern.hasMatch(text);
  }

  static List<_MealVariant> _selectPool({
    required MealSlot slot,
    required DietType dietType,
    required DailyFocusMode focusMode,
    required FitnessGoal goal,
    required HealthCondition condition,
  }) {
    if (slot == MealSlot.preWorkout) {
      return switch (dietType) {
        DietType.omnivore => const [
          _MealVariant(
            ['🍌 1 Chuối chín', '🍠 1 Khoai lang nhỏ', '🥚 1 Trứng luộc'],
            'Nạp tinh bột vừa phải trước tập 60–90p giúp giữ sức bền.',
            260,
            'Carb nhanh + Đạm nhẹ',
          ),
          _MealVariant(
            ['🥣 Yến mạch ấm', '🥛 Sữa tươi ít đường', '🍓 Quả mọng'],
            'Giải phóng năng lượng đều suốt buổi tập không gây nặng bụng.',
            280,
            'GI trung bình · Bền sức',
          ),
        ],
        DietType.vegetarian => const [
          _MealVariant(
            ['🍌 1 Chuối', '🍞 Bánh mì nguyên cám', '🥚 1 Trứng ốp la'],
            'Nạp năng lượng nhẹ trước tập 60–90p.',
            270,
            'Carb phức + Đạm trứng',
          ),
          _MealVariant(
            ['🥣 Yến mạch', '🥛 Sữa chua Hy Lạp', '🍓 Dâu tây'],
            'Nhẹ bụng, dễ tiêu hóa trước khi vận động.',
            250,
            'Nhẹ bụng · Giàu lợi khuẩn',
          ),
        ],
        DietType.vegan => const [
          _MealVariant(
            ['🍌 1 Chuối', '🥜 1 thìa bơ đậu phộng', '🍞 Bánh mì nguyên cám'],
            'Năng lượng thực vật ổn định đường huyết trước buổi tập.',
            280,
            'Thuần chay · Bền năng lượng',
          ),
          _MealVariant(
            ['🍠 Khoai lang luộc', '🥛 Sữa đậu nành không đường'],
            'Tinh bột chậm + đạm thực vật nhẹ bụng trước tập.',
            240,
            'Tinh bột chậm · Đạm đậu nành',
          ),
        ],
      };
    }

    if (slot == MealSlot.postWorkout) {
      return switch (dietType) {
        DietType.omnivore => const [
          _MealVariant(
            ['🍗 150g Ức gà áp chảo', '🍚 Cơm gạo lứt', '🥦 Bông cải xanh'],
            'Bù đạm phục hồi cơ và bù 300ml nước điện giải sau tập.',
            480,
            'Đạm cao 35g · Phục hồi cơ',
          ),
          _MealVariant(
            ['🐟 Cá hồi áp chảo', '🥔 Khoai tây nghiền', '🥗 Salad rau xanh'],
            'Giàu đạm chất lượng cao và Omega-3 giảm đau mỏi cơ.',
            510,
            'Đạm cao · Giàu Omega-3',
          ),
        ],
        DietType.vegetarian => const [
          _MealVariant(
            ['🥚 2 Trứng luộc', '🥛 Sữa chua Hy Lạp', '🍌 Chuối & yến mạch'],
            'Đạm hoàn chỉnh giúp phục hồi sợi cơ nhanh sau tập.',
            420,
            'Đạm hoàn chỉnh · Bù glycogen',
          ),
          _MealVariant(
            ['🧈 Đậu phụ áp chảo', '🍄 Nấm đông cô', '🍚 Cơm gạo lứt'],
            'Kết hợp đạm thực vật và tinh bột phục hồi glycogen.',
            440,
            'Đạm thực vật · Giàu khoáng',
          ),
        ],
        DietType.vegan => const [
          _MealVariant(
            ['🧈 Đậu phụ / Tempeh', '🫘 Đậu lăng trộn salad', '🍚 Cơm gạo lứt'],
            'Đủ 9 axit amin thiết yếu để tổng hợp cơ bắp sau tập.',
            450,
            'Đạm thực vật hoàn chỉnh',
          ),
          _MealVariant(
            ['🥛 Sữa đậu nành giàu đạm', '🌾 Yến mạch', '🥜 Hạt bí & hạt chia'],
            'Hấp thu nhanh, bù nước và đạm thực vật sau tập.',
            390,
            'Hấp thu nhanh · Giàu kẽm',
          ),
        ],
      };
    }

    if (slot == MealSlot.snack) {
      return _selectSnackPool(dietType: dietType, focusMode: focusMode);
    }

    if (dietType == DietType.vegan) {
      return _selectVeganMainPool(slot: slot, focusMode: focusMode);
    }

    if (dietType == DietType.vegetarian) {
      return _selectVegetarianMainPool(slot: slot, focusMode: focusMode);
    }

    return _selectOmnivoreMainPool(slot: slot, focusMode: focusMode);
  }

  static List<_MealVariant> _selectSnackPool({
    required DietType dietType,
    required DailyFocusMode focusMode,
  }) {
    return switch (dietType) {
      DietType.omnivore => switch (focusMode) {
        DailyFocusMode.brainFocus => const [
          _MealVariant(
            ['🥛 Sữa chua không đường', '🌰 1 nắm óc chó & hạnh nhân'],
            'Giàu Omega-3 và lợi khuẩn giữ não tỉnh táo cuối chiều.',
            210,
            'Omega-3 bổ não · GI thấp',
          ),
          _MealVariant(
            ['🍏 1 Quả táo / ổi', '🥚 1 Trứng luộc'],
            'Cân bằng chất xơ và đạm nhẹ giữ tập trung.',
            180,
            'Đạm nhẹ · Giàu xơ',
          ),
        ],
        DailyFocusMode.staminaPhysical => const [
          _MealVariant(
            ['🍌 1 Chuối chín', '🥚 1 Trứng luộc', '🥛 Sữa tươi ít đường'],
            'Bù kali và đạm duy trì sức bền vận động buổi chiều.',
            250,
            'Bền sức · Bù điện giải',
          ),
          _MealVariant(
            ['🍠 1 Khoai lang nhỏ', '🥜 1 nắm hạnh nhân'],
            'Tinh bột chậm chống tụt đường huyết khi di chuyển nhiều.',
            240,
            'Carb chậm · Năng lượng bền',
          ),
        ],
        DailyFocusMode.leanAntiBloat => const [
          _MealVariant(
            ['🥒 Dưa leo & cần tây', '🥚 2 Lòng trắng trứng', '🫐 Quả mọng'],
            'Ít natri, chống tích nước và giữ bụng phẳng nhẹ.',
            140,
            'Ít calo · Chống tích nước',
          ),
          _MealVariant(
            ['🥛 Sữa chua Hy Lạp', '🍓 Dâu tây / Táo xanh'],
            'Giàu lợi khuẩn tiêu hóa, ít đường, không gây đầy hơi.',
            160,
            'Đạm tinh · Nhẹ bụng',
          ),
        ],
        DailyFocusMode.digestiveComfort => const [
          _MealVariant(
            ['🍌 1 Quả chuối chín mềm', '🥣 Cháo yến mạch loãng ấm'],
            'Trung hòa axit dạ dày, êm dịu niêm mạc tiêu hóa.',
            175,
            'Ấm mềm · Êm dạ dày',
          ),
          _MealVariant(
            ['🥛 Sữa ấm ít béo', '🍞 Bánh quy yến mạch lạt'],
            'Nhẹ nhàng chống đói mà không gây chướng hơi.',
            185,
            'Dễ tiêu · Ít axit',
          ),
        ],
        DailyFocusMode.quickBudget => const [
          _MealVariant(
            ['🍌 1 Quả chuối', '🥜 1 nắm lạc rang'],
            'Rẻ, tiện lợi, nạp năng lượng nhanh trong 2 phút.',
            210,
            'Tiết kiệm · Nhanh gọn',
          ),
          _MealVariant(
            ['🥛 1 Hộp sữa chua không đường', '🍏 1 Quả ổi'],
            'Mua dễ ở mọi cửa hàng, giàu vitamin C.',
            170,
            'Tiện lợi · Giàu Vitamin C',
          ),
        ],
      },
      DietType.vegetarian => switch (focusMode) {
        DailyFocusMode.brainFocus => const [
          _MealVariant(
            ['🥛 Sữa chua Hy Lạp không đường', '🌰 Hạt óc chó & việt quất'],
            'Chống oxy hóa và giữ sự tập trung sâu buổi chiều.',
            205,
            'Bổ não · GI thấp',
          ),
          _MealVariant(
            ['🥚 1 Trứng luộc', '🍏 1 Quả táo xanh'],
            'Bổ sung Choline và chất xơ không gây buồn ngủ.',
            175,
            'Đạm trứng · Tỉnh táo',
          ),
        ],
        DailyFocusMode.staminaPhysical => const [
          _MealVariant(
            ['🍌 1 Chuối chín', '🧀 1 Miếng phô mai ít béo', '🍞 Bánh mì đen'],
            'Nạp năng lượng bền cho ca chiều năng động.',
            245,
            'Bền sức · Giàu canxi',
          ),
          _MealVariant(
            ['🥣 Yến mạch ngâm sữa chua', '🥜 Hạt điều rang'],
            'Phục hồi năng lượng ổn định và no lâu.',
            235,
            'Carb phức · Chất béo tốt',
          ),
        ],
        DailyFocusMode.leanAntiBloat => const [
          _MealVariant(
            ['🥒 Dưa leo & cần tây', '🥛 Sữa chua Hy Lạp ít béo'],
            'Thanh nhiệt, ít muối, hạn chế giữ nước.',
            145,
            'Nhẹ bụng · Ít natri',
          ),
          _MealVariant(
            ['🍓 Quả mọng / Táo xanh', '🥚 2 Lòng trắng trứng luộc'],
            'Ít calo, giữ vóc dáng gọn gàng.',
            135,
            'Ít calo · Đạm sạch',
          ),
        ],
        DailyFocusMode.digestiveComfort => const [
          _MealVariant(
            ['🍲 Chè hạt sen yến mạch ấm ít ngọt', '🍌 Chuối chín'],
            'Ấm bụng, an thần nhẹ và êm dịu dạ dày.',
            180,
            'Ấm mềm · Dễ tiêu',
          ),
          _MealVariant(
            ['🥛 Sữa ấm không đường', '🍞 Bánh quy yến mạch mềm'],
            'Giảm cồn cào dạ dày giữa buổi chiều.',
            175,
            'Trung hòa axit · Nhẹ dạ',
          ),
        ],
        DailyFocusMode.quickBudget => const [
          _MealVariant(
            ['🍌 1 Quả chuối', '🥛 1 Hộp sữa chua không đường'],
            'Nhanh gọn 1 phút, tiết kiệm và dễ mua.',
            180,
            'Tiết kiệm · Đủ lợi khuẩn',
          ),
          _MealVariant(
            ['🍏 1 Quả ổi', '🥜 1 nắm lạc rang'],
            'Rẻ, giòn ngon và giàu chất xơ.',
            195,
            'Bình dân · No lâu',
          ),
        ],
      },
      DietType.vegan => switch (focusMode) {
        DailyFocusMode.brainFocus => const [
          _MealVariant(
            ['🥛 Sữa đậu nành không đường', '🌰 1 nắm hạt óc chó & hạt bí'],
            'Bổ sung Omega-3 thực vật và magie giúp trí não sắc bén.',
            210,
            'Thuần chay · Bổ não',
          ),
          _MealVariant(
            ['🍏 1 Quả táo', '🥜 1 thìa bơ hạnh nhân'],
            'Đường huyết ổn định, giữ tập trung liên tục.',
            195,
            'GI thấp · Chất béo tốt',
          ),
        ],
        DailyFocusMode.staminaPhysical => const [
          _MealVariant(
            ['🍌 1 Quả chuối', '🥜 Bơ đậu phộng', '🍞 1 Lát bánh mì nguyên cám'],
            'Năng lượng thực vật dồi dào cho buổi chiều vận động.',
            255,
            'Bền sức · Thuần thực vật',
          ),
          _MealVariant(
            ['🍠 Khoai lang hấp', '🥛 Sữa hạt giàu đạm'],
            'Bù glycogen và khoáng chất tự nhiên.',
            230,
            'Carb chậm · Đạm hạt',
          ),
        ],
        DailyFocusMode.leanAntiBloat => const [
          _MealVariant(
            ['🥒 Dưa leo & cần tây tươi', '🫐 Quả mọng & hạt chia'],
            'Giàu nước và kali giúp thanh lọc, nhẹ bụng.',
            130,
            'Thanh lọc · Ít calo',
          ),
          _MealVariant(
            ['🍏 1 Quả ổi / Táo xanh', '🌰 6–8 Hạt hạnh nhân'],
            'Giàu chất xơ, không gây chướng hơi.',
            155,
            'Nhẹ bụng · Giàu xơ',
          ),
        ],
        DailyFocusMode.digestiveComfort => const [
          _MealVariant(
            ['🥛 Sữa yến mạch / đậu nành ấm', '🍌 1 Quả chuối chín mềm'],
            'Ấm dịu niêm mạc dạ dày, dễ tiêu hóa.',
            180,
            'Ấm mềm · Êm bụng',
          ),
          _MealVariant(
            ['🍲 Súp bí đỏ hạt sen chén nhỏ ấm'],
            'Mềm mịn, nhẹ dạ dày vào xế chiều.',
            165,
            'Mềm ấm · Dễ hấp thu',
          ),
        ],
        DailyFocusMode.quickBudget => const [
          _MealVariant(
            ['🍏 1 Quả ổi / chuối', '🥜 1 nắm lạc rang'],
            'Rẻ, tiện mang theo, giàu năng lượng sạch.',
            195,
            'Tiết kiệm · Tiện lợi',
          ),
          _MealVariant(
            ['🥛 1 Hộp sữa đậu nành ít đường', '🍠 1/2 Khoai lang luộc'],
            'Dễ tìm mua ở mọi tiệm tạp hóa.',
            190,
            'Nhanh gọn · Thuần chay',
          ),
        ],
      },
    };
  }

  static List<_MealVariant> _selectVeganMainPool({
    required MealSlot slot,
    required DailyFocusMode focusMode,
  }) {
    return switch (focusMode) {
      DailyFocusMode.brainFocus => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🥣 Yến mạch nấu', '🥛 Sữa đậu nành không đường', '🌰 Hạt óc chó & hạt chia'],
            'Giàu ALA Omega-3 thực vật và tinh bột chậm giữ tập trung suốt sáng.',
            380,
            'Bổ não · GI thấp',
          ),
          _MealVariant(
            ['🍞 Bánh mì nguyên cám', '🥑 Bơ lát', '🧈 Đậu phụ áp chảo nghệ'],
            'Chất béo tốt kết hợp đạm đậu nành nuôi dưỡng trí não.',
            410,
            'Chất béo tốt · Tỉnh táo',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🧈 Đậu phụ sốt cà chua', '🍚 Cơm gạo lứt', '🥦 Bông cải xanh hấp'],
            'Đạm đậu nành + ngũ cốc nguyên cám đủ axit amin, không gây buồn ngủ chiều.',
            460,
            'Đạm thực vật · GI thấp',
          ),
          _MealVariant(
            ['🫘 Đậu lăng hầm nấm đông cô', '🍠 Khoai lang', '🫑 Salad ớt chuông'],
            'Ổn định đường huyết cho ca làm việc chiều sâu.',
            440,
            'Giàu sắt & chất xơ',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🧈 Đậu phụ non hấp gừng', '🥬 Rau cải luộc', '🥣 Canh rong biển'],
            'Nhẹ bụng buổi tối, giàu magie hỗ trợ ngủ sâu.',
            350,
            'Nhẹ bụng · Dễ ngủ',
          ),
          _MealVariant(
            ['🍄 Nấm hương xào dầu ô-liu nhẹ', '🥦 Bông cải hấp', '🍚 1/2 Chén cơm lứt'],
            'Thanh đạm, tiêu hóa gọn trước giờ ngủ.',
            360,
            'Ít calo · Giàu chất xơ',
          ),
        ],
      },
      DailyFocusMode.staminaPhysical => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🍜 Bún / Phở chay nấm đông cô', '🧈 Đậu phụ chiên không dầu', '🥬 Giá & rau thơm'],
            'Nạp đủ tinh bột và đạm thực vật cho buổi sáng vận động nhiều.',
            450,
            'Bền sức · Đủ năng lượng',
          ),
          _MealVariant(
            ['🍠 Khoai lang lớn', '🥜 Bơ đậu phộng', '🥛 Sữa đậu nành giàu đạm'],
            'Năng lượng dồi dào kéo dài 4–5 giờ liên tục.',
            460,
            'Carb phức · Đạm cao',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🧈 Tempeh / Đậu phụ kho nấm', '🫘 Đậu đen hầm', '🍚 1.5 Chén cơm gạo lứt', '🥬 Canh rau'],
            'Bù năng lượng và khoáng chất cho hoạt động thể chất cường độ cao.',
            540,
            'Năng lượng cao · Bền cơ',
          ),
          _MealVariant(
            ['🍄 Nấm bào ngư xào sả ớt nhẹ', '🧈 Đậu phụ', '🍚 Cơm mềm', '🥦 Rau luộc'],
            'Đủ đạm thực vật và tinh bột phục hồi thể lực.',
            510,
            'Phục hồi sức bền',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🫘 Đậu lăng hầm khoai lang', '🧈 Đậu phụ áp chảo', '🥬 Cải thìa hấp'],
            'Bồi bổ cơ bắp thực vật sau ngày dài vận động.',
            430,
            'Đạm thực vật · Bù khoáng',
          ),
          _MealVariant(
            ['🍲 Lẩu / Canh nấm thập cẩm đậu phụ', '🍜 Ít bún gạo lứt'],
            'Ấm nóng, bù nước và điện giải tự nhiên.',
            410,
            'Ấm cơ thể · Dễ tiêu',
          ),
        ],
      },
      DailyFocusMode.leanAntiBloat => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🥣 Yến mạch hạt chia nước ấm', '🫐 Quả mọng', '🥒 Dưa leo'],
            'Ít natri, giàu chất xơ hòa tan giúp bụng phẳng nhẹ.',
            310,
            'Chống tích nước · Nhẹ dáng',
          ),
          _MealVariant(
            ['🥑 Nửa quả bơ', '🧈 Đậu phụ non hấp nhạt', '🍏 Táo xanh'],
            'Thanh lọc buổi sáng, hạn chế giữ nước.',
            300,
            'Ít muối · Giàu kali',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🧈 Đậu phụ hấp sả gừng', '🥗 Măng tây & dưa leo', '🍠 1/2 Khoai lang'],
            'Chế biến hấp sạch, không dầu mỡ gây đầy bụng.',
            380,
            'Ít dầu mỡ · Giữ dáng',
          ),
          _MealVariant(
            ['🍄 Salad nấm bào ngư hấp', '🫘 Đậu Hà Lan luộc', '🫑 Ớt chuông'],
            'Giàu đạm thực vật nhẹ nhàng, tránh chướng hơi.',
            360,
            'Thanh mảnh · Giàu xơ',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🥣 Canh bí đao nấm hương nhạt muối', '🧈 Đậu phụ non hấp', '🥬 Cải xanh luộc'],
            'Thải muối dư thừa buổi tối để sáng hôm sau nhẹ nhõm.',
            290,
            'Ít calo · Chống phù nề',
          ),
          _MealVariant(
            ['🥗 Bí ngòi & bông cải hấp', '🍄 Nấm kim châm trụng', '🥑 Vài lát bơ'],
            'Rất ít tinh bột đêm, giữ vòng eo nhẹ nhàng.',
            300,
            'Low-carb tối · Nhẹ bụng',
          ),
        ],
      },
      DailyFocusMode.digestiveComfort => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🍲 Cháo đậu xanh yến mạch ấm mềm', '🍄 Nấm hương băm nhỏ'],
            'Ấm bụng, bao phủ và làm dịu niêm mạc dạ dày buổi sáng.',
            330,
            'Ấm mềm · Êm tiêu hóa',
          ),
          _MealVariant(
            ['🥛 Sữa đậu nành ấm không đường', '🍠 Khoai lang hấp chín mềm'],
            'Dễ nhai nuốt, không gây kích ứng axit.',
            320,
            'Mềm dịu · Dễ hấp thu',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🍲 Súp bí đỏ đậu lăng nấu nhừ', '🧈 Đậu phụ non mềm', '🍚 Cơm nấu mềm'],
            'Hạn chế gia vị cay nóng và dầu mỡ để dạ dày nhẹ việc.',
            410,
            'Mềm nhừ · Ít gia vị',
          ),
          _MealVariant(
            ['🍄 Nấm hương hấp đậu phụ non', '🥣 Canh mướp / bí đỏ mềm', '🍚 Cơm mềm'],
            'Thanh dịu, chống trào ngược và đầy hơi sau ăn.',
            400,
            'Êm dạ dày · Thanh đạm',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🍲 Cháo hạt sen nấm đông cô ấm', '🧈 Đậu phụ non hấp'],
            'Ấm nóng dễ tiêu trước khi ngủ, giảm áp lực dạ dày ban đêm.',
            310,
            'Ấm êm · Ngủ ngon',
          ),
          _MealVariant(
            ['🍲 Súp khoai tây cà rốt đậu Hà Lan nghiền ấm', '🥬 Rau cải nấu mềm'],
            'Mềm mịn, thân thiện với hệ tiêu hóa nhạy cảm.',
            320,
            'Dễ tiêu · Chống đầy bụng',
          ),
        ],
      },
      DailyFocusMode.quickBudget => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🍠 1 Củ khoai lang luộc', '🥛 1 Hộp sữa đậu nành không đường'],
            'Chuẩn bị dưới 3 phút, tiết kiệm nhưng vẫn đủ đạm & xơ.',
            320,
            'Tiết kiệm · 3 phút',
          ),
          _MealVariant(
            ['🍞 Bánh mì nguyên cám', '🥜 Bơ đậu phộng', '🍌 1 Quả chuối'],
            'Nhanh gọn mang đi học/đi làm, nguyên liệu rẻ dễ bảo quản.',
            390,
            'Nhanh gọn · Năng lượng sạch',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🧈 Đậu phụ rán ít dầu sốt cà', '🥬 Rau muống / cải luộc', '🍚 Cơm trắng/lứt'],
            'Món chay bình dân dễ mua hoặc nấu nhanh trong 15 phút.',
            450,
            'Cơm chay tiết kiệm',
          ),
          _MealVariant(
            ['🍄 Nấm bào ngư xào cải xanh', '🧈 Đậu phụ luộc', '🍚 Cơm vừa'],
            'Ít nguyên liệu, chi phí thấp vẫn trọn dinh dưỡng.',
            430,
            'Rẻ · Dễ chuẩn bị',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🥣 Canh cải nấu đậu phụ gừng', '🥜 Lạc rang muối nhạt', '🍚 Ít cơm'],
            'Nấu siêu tốc 10 phút sau giờ làm, nhẹ ví nhẹ bụng.',
            360,
            '10 phút · Nhẹ bụng',
          ),
          _MealVariant(
            ['🧈 Đậu phụ luộc chấm tương nhạt', '🥬 Bắp cải luộc', '🍠 1 Củ khoai nhỏ'],
            'Đơn giản tối đa, sạch sẽ và tiết kiệm.',
            340,
            'Tối giản · Thanh đạm',
          ),
        ],
      },
    };
  }

  static List<_MealVariant> _selectVegetarianMainPool({
    required MealSlot slot,
    required DailyFocusMode focusMode,
  }) {
    return switch (focusMode) {
      DailyFocusMode.brainFocus => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🥚 2 Trứng luộc', '🍞 Bánh mì nguyên cám', '🥑 Bơ & cà chua'],
            'Giàu Choline từ trứng giúp tăng cường trí nhớ và tập trung buổi sáng.',
            400,
            'Giàu Choline · Tỉnh táo',
          ),
          _MealVariant(
            ['🥣 Yến mạch', '🥛 Sữa chua Hy Lạp', '🌰 Hạt óc chó'],
            'Chỉ số GI thấp, nuôi dưỡng trí não bền bỉ suốt ca sáng.',
            380,
            'Omega-3 hạt · GI thấp',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🧈 Đậu phụ hấp nấm đông cô', '🥚 Trứng hấp', '🥦 Bông cải luộc', '🍚 Cơm gạo lứt'],
            'Cân bằng đạm thực vật + trứng, không gây buồn ngủ sau bữa trưa.',
            470,
            'Đạm kép · Tập trung chiều',
          ),
          _MealVariant(
            ['🫘 Đậu lăng hầm cà rốt', '🧀 Salad phô mai ít béo', '🍠 Khoai lang'],
            'Giải phóng năng lượng chậm giúp làm việc trí óc hiệu quả.',
            450,
            'Carb chậm · Giàu B12',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🧈 Đậu phụ non sốt nấm', '🥬 Canh bí đao', '🥚 1 Trứng chưng nhẹ'],
            'Thanh đạm, giàu tryptophan hỗ trợ giấc ngủ sâu.',
            360,
            'Nhẹ bụng · Ngủ sâu',
          ),
          _MealVariant(
            ['🍄 Nấm bào ngư hấp gừng', '🥦 Rau củ luộc', '🥛 Sữa ấm ít béo'],
            'Thư giãn thần kinh và tiêu hóa nhẹ nhàng buổi tối.',
            340,
            'Êm dịu · Ít tinh bột',
          ),
        ],
      },
      DailyFocusMode.staminaPhysical => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🍜 Bún / Phở chay nước ấm', '🥚 2 Trứng chần', '🧈 Đậu phụ'],
            'Đủ tinh bột phức và đạm hoàn chỉnh cho buổi sáng vận động.',
            460,
            'Đạm cao · Bền sức',
          ),
          _MealVariant(
            ['🍞 2 Lát bánh mì nguyên cám', '🥚 Trứng ốp la', '🥛 Ly sữa tươi không đường'],
            'Bổ sung năng lượng và canxi cho cơ xương dẻo dai.',
            450,
            'Giàu đạm & Canxi',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🥚 Trứng cuộn nấm hương', '🧈 Đậu phụ kho nhạt', '🍚 1.5 Chén cơm lứt', '🥬 Canh rau'],
            'Nạp vững năng lượng cho buổi chiều di chuyển hoặc tập luyện.',
            540,
            'Năng lượng bền · Đủ chất',
          ),
          _MealVariant(
            ['🍝 Mì ngũ cốc sốt cà nấm', '🧀 Phô mai ít béo', '🥦 Bông cải xanh'],
            'Phục hồi glycogen và sức bền thể chất.',
            510,
            'Carb phức · Phục hồi cơ',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🧈 Đậu phụ áp chảo', '🥚 2 Trứng luộc', '🍠 Khoai lang & 🥬 Rau luộc'],
            'Bù đạm phục hồi cơ bắp sau ngày vận động mà không cần thịt cá.',
            430,
            'Đạm chay hoàn chỉnh',
          ),
          _MealVariant(
            ['🫘 Súp đậu đỏ hạt sen', '🧀 Bánh mì đen phô mai nhẹ', '🥗 Salad rau'],
            'No êm và bù khoáng chất buổi tối.',
            410,
            'Giàu sắt & Canxi',
          ),
        ],
      },
      DailyFocusMode.leanAntiBloat => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🥚 3 Lòng trắng + 1 Trứng luộc', '🥒 Dưa leo', '🫐 Quả mọng'],
            'Đạm tinh khiết ít natri, giảm tích nước giúp gương mặt thanh thoát.',
            290,
            'Ít muối · Chống phù nề',
          ),
          _MealVariant(
            ['🥣 Yến mạch nước ấm', '🥛 Sữa chua Hy Lạp không đường', '🍏 Táo xanh'],
            'Giàu lợi khuẩn giúp bụng phẳng nhẹ suốt buổi sáng.',
            320,
            'Probiotic · Nhẹ bụng',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🧈 Đậu phụ non hấp gừng', '🥚 1 Trứng luộc', '🥗 Măng tây & cần tây', '🍠 1/2 Khoai'],
            'Không dầu mỡ chiên xào, hạn chế tối đa đầy hơi.',
            380,
            'Sạch dầu mỡ · Giữ dáng',
          ),
          _MealVariant(
            ['🍄 Salad nấm hương & trứng chần', '🥒 Dưa leo', '🫑 Ớt chuông'],
            'Ít calo nhưng no lâu nhờ đạm và chất xơ tự nhiên.',
            350,
            'Ít calo · Giàu kali',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🥣 Canh bí đao đậu phụ non nhạt', '🥚 Lòng trắng trứng hấp', '🥬 Cải luộc'],
            'Nhạt muối, thanh lọc nhẹ nhàng trước khi ngủ.',
            290,
            'Thanh đạm · Bụng nhẹ',
          ),
          _MealVariant(
            ['🍄 Nấm kim châm & bông cải hấp', '🥛 Hũ sữa chua không đường'],
            'Tiêu hóa gọn nhẹ, sáng dậy không nặng mặt.',
            280,
            'Low-carb tối · Dễ tiêu',
          ),
        ],
      },
      DailyFocusMode.digestiveComfort => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🍲 Cháo yến mạch trứng non ấm', '🥬 Hành ngò mềm'],
            'Món ấm mềm trung hòa dịch vị, êm dịu dạ dày buổi sáng.',
            340,
            'Ấm mềm · Êm dạ dày',
          ),
          _MealVariant(
            ['🍞 Bánh mì mềm áp chảo khô', '🥛 Sữa ấm không đường', '🍌 Chuối chín'],
            'Nhẹ nhàng, dễ tiêu hóa và không gây ợ chua.',
            350,
            'Dễ tiêu · Ít axit',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🥚 Trứng chưng đậu phụ non mềm', '🥣 Canh bí đỏ nấu nhừ', '🍚 Cơm mềm'],
            'Mềm mịn, ít gia vị kích ứng, rất hợp dạ dày nhạy cảm.',
            420,
            'Mềm ấm · Thân thiện tiêu hóa',
          ),
          _MealVariant(
            ['🍲 Súp nấm hương khoai tây sữa tươi ấm', '🥬 Rau củ luộc mềm'],
            'Dễ nuốt, giảm co bóp dạ dày quá sức buổi trưa.',
            400,
            'Êm bụng · Bổ dưỡng',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🍲 Cháo nấm hạt sen ấm', '🥚 1 Trứng hấp mềm'],
            'Thư giãn hệ tiêu hóa và chống trào ngược ban đêm.',
            320,
            'Ấm dịu · Ngủ ngon',
          ),
          _MealVariant(
            ['🧈 Đậu phụ non hấp nước tương nhạt', '🥣 Canh mướp mồng tơi mềm'],
            'Thanh mát, nhẹ bụng trước giờ nghỉ ngơi.',
            300,
            'Nhẹ dạ · Dễ ngủ',
          ),
        ],
      },
      DailyFocusMode.quickBudget => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🥚 2 Trứng ốp la ít dầu', '🥖 1 Bánh mì', '🥒 Dưa leo'],
            'Làm xong trong 4 phút, rẻ và đủ đạm khởi đầu ngày.',
            390,
            'Tiết kiệm · 4 phút',
          ),
          _MealVariant(
            ['🍠 1 Củ khoai lang', '🥛 1 Hộp sữa tươi không đường', '🥚 1 Trứng luộc'],
            'Tiện mang đi, nguyên liệu bình dân sẵn có quanh năm.',
            370,
            'Bình dân · Đủ chất',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🥚 Trứng chiên đậu phụ', '🥬 Rau luộc', '🥣 Canh cà chua trứng', '🍚 Cơm vừa'],
            'Thực đơn cơm nhà tiết kiệm, nấu nhanh trong 12 phút.',
            460,
            'Cơm chay bình dân',
          ),
          _MealVariant(
            ['🧈 Đậu phụ sốt cà', '🥚 1 Trứng luộc', '🥒 Dưa leo', '🍚 Cơm trắng/lứt'],
            'Dễ chuẩn bị hộp cơm mang theo với chi phí tối ưu.',
            440,
            'Gọn nhẹ · Tiết kiệm',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🥣 Canh cà chua trứng ấm', '🧈 Đậu phụ luộc', '🍚 Ít cơm'],
            'Nấu nhanh 10 phút buổi tối, ấm bụng và nhẹ chi phí.',
            350,
            '10 phút · Dễ nấu',
          ),
          _MealVariant(
            ['🥚 Trứng luộc', '🥬 Bắp cải luộc', '🍠 Khoai lang nhỏ'],
            'Ít rửa dọn, sạch gọn sau ngày bận rộn.',
            330,
            'Tối giản · Nhẹ bụng',
          ),
        ],
      },
    };
  }

  static List<_MealVariant> _selectOmnivoreMainPool({
    required MealSlot slot,
    required DailyFocusMode focusMode,
  }) {
    return switch (focusMode) {
      DailyFocusMode.leanAntiBloat => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🥚 3 Lòng trắng + 1 Trứng', '🥒 Dưa leo', '🫐 Quả mọng'],
            'Giàu đạm, ít muối, giảm giữ nước giúp gương mặt gọn nét.',
            310,
            'Đạm tinh · Chống tích nước',
          ),
          _MealVariant(
            ['🥣 Yến mạch nước ấm', '🥛 Sữa chua không đường', '🍏 Táo xanh'],
            'Giàu chất xơ hòa tan giúp nhẹ bụng trước giờ lên hình/sự kiện.',
            330,
            'Giàu xơ · Nhẹ bụng',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🍗 150g Ức gà hấp gừng', '🥗 Măng tây / Rau luộc', '🍠 1/2 Khoai'],
            'Sạch, không dầu mỡ, hạn chế đồ sinh khí gây chướng bụng.',
            410,
            'Đạm nạc · Không dầu mỡ',
          ),
          _MealVariant(
            ['🐟 Cá diêu hồng / Cá hồi hấp', '🥒 Dưa leo & cần tây', '🍚 Ít cơm'],
            'Đạm dễ tiêu kèm rau giàu kali giúp thải muối dư thừa.',
            420,
            'Giàu kali · Giữ dáng',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🐟 Cá hấp gừng', '🥬 Rau cải luộc nhạt', '🥣 Canh bí đao'],
            'Nhạt muối, nhẹ bụng buổi tối để sáng hôm sau không phù nề.',
            340,
            'Ít muối · Chống phù nề',
          ),
          _MealVariant(
            ['🦐 Tôm hấp sả', '🥦 Bông cải hấp', '🥗 Salad trộn chanh'],
            'Ít calo nhưng vẫn đủ đạm giữ cơ.',
            320,
            'Ít calo · Đạm sạch',
          ),
        ],
      },
      DailyFocusMode.digestiveComfort => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🍲 Cháo yến mạch thịt băm', '🥚 1 Trứng mềm'],
            'Món ấm mềm trung hòa axit dạ dày, ăn trong 30–45p sau khi thức.',
            360,
            'Ấm mềm · Êm dạ dày',
          ),
          _MealVariant(
            ['🍜 Bún / Phở nước trong ít béo', '🥬 Rau trụng mềm'],
            'Ấm bụng, dễ nuốt, phù hợp cả người lớn tuổi và dạ dày nhạy cảm.',
            390,
            'Nước trong · Dễ tiêu',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🐟 Cá kho nhạt / hấp', '🥬 Rau củ luộc mềm', '🍚 Cơm mềm'],
            'Giảm dầu mỡ và gia vị cay nóng, dễ tiêu hóa.',
            440,
            'Mềm nhạt · Êm bụng',
          ),
          _MealVariant(
            ['🥩 Thịt nạc băm hấp', '🥣 Canh bí đỏ mềm', '🍚 Cơm vừa'],
            'Bổ dưỡng, ít muối và thân thiện tim mạch.',
            450,
            'Ít muối · Thân thiện tim mạch',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🍲 Súp gà rau củ ấm', '🧈 Đậu phụ non'],
            'Dễ tiêu hóa ban đêm, hạn chế trào ngược.',
            330,
            'Ấm nhẹ · Chống trào ngược',
          ),
          _MealVariant(
            ['🐟 Cháo cá hồi đậu xanh', '🥬 Rau cải băm nhỏ'],
            'Nhẹ nhàng trước giờ ngủ, tránh đầy bụng.',
            350,
            'Mềm dịu · Ngủ êm',
          ),
        ],
      },
      DailyFocusMode.staminaPhysical => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🍜 Phở bò tái nạm ít mỡ', '🥚 1 Trứng chần', '🥬 Thêm rau'],
            'Đủ tinh bột phức và đạm cho người vận động / đi đường nhiều.',
            480,
            'Bền sức · Giàu sắt & đạm',
          ),
          _MealVariant(
            ['🍚 Cơm tấm thịt nạc / ức gà', '🥚 Trứng ốp', '🥒 Dưa leo'],
            'Bền sức 4–5 tiếng lao động hoặc di chuyển liên tục.',
            520,
            'Năng lượng cao · No lâu',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🍗 Đùi gà bỏ da / Thịt nạc', '🍚 1.5 chén cơm', '🥬 Canh rau'],
            'Nạp đủ năng lượng phục hồi cho ca chiều cường độ cao.',
            580,
            'Bù sức · Đạm & Carb chuẩn',
          ),
          _MealVariant(
            ['🐟 Cá thu sốt cà', '🍚 Cơm gạo lứt/trắng', '🥦 Rau xào ít dầu'],
            'Cân bằng đạm, tinh bột và khoáng chất.',
            540,
            'Bền cơ · Giàu khoáng',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🥩 Thịt nạc / Cá áp chảo', '🍠 Khoai lang / Cơm', '🥬 Canh ấm'],
            'Phục hồi cơ bắp và năng lượng sau ngày dài vận động.',
            470,
            'Phục hồi cơ · Đủ chất',
          ),
          _MealVariant(
            ['🦐 Tôm thịt rim nhạt', '🍚 1 chén cơm', '🥬 Rau muống luộc'],
            'Dễ ăn kiểu cơm nhà, đủ chất.',
            460,
            'Cơm nhà phục hồi sức',
          ),
        ],
      },
      DailyFocusMode.quickBudget => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🥚 2 Trứng ốp la', '🥖 1 Bánh mì', '🥒 Dưa leo'],
            'Nhanh gọn dưới 5 phút, chi phí tiết kiệm vẫn đủ đạm.',
            410,
            'Tiết kiệm · 5 phút',
          ),
          _MealVariant(
            ['🍠 1 Củ khoai lang', '🥛 1 Hộp sữa tươi không đường'],
            'Mua tiện lợi ngay trên đường đi học/đi làm.',
            330,
            'Tiện lợi · Rẻ & Sạch',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🍗 Cơm ức gà / Thịt luộc', '🥬 Rau luộc', '🥣 Canh'],
            'Dễ chọn ở bất kỳ quán cơm văn phòng / cơm bình dân nào.',
            480,
            'Cơm bình dân cân bằng',
          ),
          _MealVariant(
            ['🥚 Trứng cuộn / Đậu thịt', '🍚 Cơm trắng', '🥒 Cà chua dưa leo'],
            'Đơn giản, rẻ và dễ chuẩn bị hộp mang đi.',
            470,
            'Tiết kiệm · Gọn hộp',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🐟 Cá nục / Cá basa kho nhạt', '🥬 Rau luộc', '🍚 Ít cơm'],
            'Cơm nhà tiết kiệm, đủ Omega-3.',
            410,
            'Tiết kiệm · Giàu Omega-3',
          ),
          _MealVariant(
            ['🥚 Canh cà chua trứng', '🧈 Đậu phụ luộc', '🍚 Cơm vừa'],
            'Nấu xong trong 10 phút, nhẹ bụng buổi tối.',
            380,
            '10 phút · Nhẹ bụng',
          ),
        ],
      },
      DailyFocusMode.brainFocus => switch (slot) {
        MealSlot.breakfast => const [
          _MealVariant(
            ['🥚 2 Trứng luộc', '🍠 Khoai lang', '🥗 Rau xanh'],
            'Giàu Choline bổ não và tinh bột chậm giữ tập trung suốt sáng.',
            390,
            'Giàu Choline · GI thấp',
          ),
          _MealVariant(
            ['🥣 Yến mạch', '🥛 Sữa chua không đường', '🌰 Hạt óc chó'],
            'Chỉ số GI thấp, tránh tụt năng lượng lúc 10h sáng.',
            370,
            'Omega-3 hạt · Tập trung',
          ),
          _MealVariant(
            ['🍞 Bánh mì nguyên cám', '🥑 Bơ', '🥚 Trứng ốp'],
            'Chất béo tốt giúp trí não tỉnh táo làm việc sâu.',
            420,
            'Chất béo tốt · Tỉnh táo',
          ),
        ],
        MealSlot.lunch => const [
          _MealVariant(
            ['🐟 Cá hồi / Cá thu', '🥦 1/2 Đĩa rau xanh', '🍚 1/4 Cơm gạo lứt'],
            'Quy tắc 2:1:1 giàu Omega-3 giúp không buồn ngủ đầu giờ chiều.',
            480,
            'Đạm cao · Giàu Omega-3',
          ),
          _MealVariant(
            ['🍗 150g Ức gà áp chảo', '🥗 Salad rau củ', '🍠 1/2 Khoai lang'],
            'Đạm nạc + tinh bột chậm giữ đường huyết ổn định.',
            450,
            'Đạm nạc · GI thấp',
          ),
          _MealVariant(
            ['🦐 Tôm xào bông cải', '🧈 Đậu phụ', '🍚 Cơm gạo lứt'],
            'Nhẹ nhàng, tỉnh táo cho ca làm việc chiều.',
            440,
            'Đạm biển nhẹ · Tỉnh táo',
          ),
        ],
        _ => const [
          _MealVariant(
            ['🐟 Cá hấp gừng', '🥬 Rau luộc', '🥣 Canh ấm'],
            'Nhẹ bụng, giàu tryptophan hỗ trợ giấc ngủ sâu.',
            370,
            'Nhẹ bụng · Hỗ trợ ngủ sâu',
          ),
          _MealVariant(
            ['🍗 Ức gà / Thịt nạc luộc', '🥦 Bông cải xanh', '🍚 Ít cơm'],
            'Kết thúc ăn trước ngủ 3 giờ để dạ dày được nghỉ ngơi.',
            390,
            'Đạm sạch · Ít tinh bột tối',
          ),
          _MealVariant(
            ['🥚 Trứng hấp nấm', '🥬 Canh rau ngót', '🥒 Dưa leo'],
            'Dễ tiêu hóa, ít tinh bột ban đêm.',
            340,
            'Dễ tiêu · Nhẹ dạ',
          ),
        ],
      },
    };
  }
}
