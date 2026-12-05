// Tên notification channel, khóa lưu cài đặt và hằng số dùng chung toàn app.

class NotificationChannelConfig {
  const NotificationChannelConfig._();

  static const String taskId = 'task';
  static const String taskName = 'Công việc';
  static const String taskDescription = 'Nhắc nhở công việc trong ngày';

  static const String mealId = 'meal';
  static const String mealName = 'Ăn uống';
  static const String mealDescription = 'Nhắc giờ ăn và gợi ý thực phẩm';

  static const String hydrationId = 'hydration';
  static const String hydrationName = 'Uống nước & Giải lao';
  static const String hydrationDescription =
      'Nhắc uống nước định kỳ, nghỉ mắt và ngừng caffeine';

  static const String sleepId = 'sleep';
  static const String sleepName = 'Giấc ngủ';
  static const String sleepDescription = 'Nhắc ngừng ăn tối, chuẩn bị ngủ và đi ngủ';

  static const String medicationId = 'medication_voice_v2';
  static const String medicationName = 'Uống thuốc & Vitamin';
  static const String medicationDescription =
      'Nhắc lịch uống thuốc, liều dùng và bổ sung vitamin đúng giờ';
  static const String medicationSoundRaw = 'uong_thuoc_voice';
  static const String medicationSoundIos = 'uong_thuoc_voice.wav';
}

class StorageKeys {
  const StorageKeys._();

  static const String userSettings = 'user_settings_v1';
  static const String bodyProfile = 'body_profile_v1';
  static const String onboardingCompleted = 'onboarding_completed_v1';
  static const String localAccounts = 'local_accounts_v1';
  static const String currentAccountId = 'current_account_id_v1';
}

class AppLimits {
  const AppLimits._();

  static const int maxIntervalSlots = 20;
  static const int intervalSlotStart = 10;
  static const int snoozeSlot = 99;
  static const int slotsPerReminder = 100;
  static const int maxScheduledWindowNotifications = 50;
  static const int maxIosScheduledNotifications = 60;
  static const int medicationNagIntervalMinutes = 5;
  static const int medicationNagSlotStart = 30;
  static const int medicationNagCountIos = 6;
  static const int medicationNagCountAndroid = 12;
}

class ScientificReference {
  const ScientificReference({
    required this.title,
    required this.organization,
    required this.url,
    required this.summary,
  });

  final String title;
  final String organization;
  final String url;
  final String summary;
}

class HealthDisclaimer {
  const HealthDisclaimer._();

  static const String text =
      'Nội dung chỉ mang tính tham khảo chung về lối sống lành mạnh cho người khỏe mạnh, '
      'không thay thế tư vấn của bác sĩ hay chuyên gia dinh dưỡng; người có bệnh nền, '
      'đang dùng thuốc hoặc có vấn đề giấc ngủ nên hỏi ý kiến chuyên gia y tế.';

  static const String medicationDisclaimer =
      'Tính năng nhắc uống thuốc chỉ hỗ trợ nhắc lại theo đúng lịch và ghi chú do người dùng tự nhập '
      'từ đơn thuốc của bác sĩ. Ứng dụng không kê đơn, không chẩn đoán bệnh, không tự động tính toán '
      'hay điều chỉnh liều dùng thuốc; hãy luôn tuân thủ chỉ định của bác sĩ hoặc dược sĩ.';

  static const List<ScientificReference> references = [
    ScientificReference(
      title: 'The Asia-Pacific Perspective: Redefining Obesity and its Treatment (Asian BMI Cutoffs)',
      organization: 'WHO Western Pacific Region (WPRO) / IOTF',
      url: 'https://iris.who.int/handle/10665/206936',
      summary:
          'Ngưỡng phân loại BMI dành cho người trưởng thành châu Á (bình thường 18.5–22.9, '
          'thừa cân ≥ 23.0, béo phì ≥ 25.0 kg/m²).',
    ),
    ScientificReference(
      title: 'A new predictive equation for resting energy expenditure in healthy individuals (Mifflin-St Jeor)',
      organization: 'NIH / PubMed (Am J Clin Nutr, 1990)',
      url: 'https://pubmed.ncbi.nlm.nih.gov/2305711/',
      summary:
          'Công thức Mifflin-St Jeor ước tính chuyển hóa cơ bản (BMR) và nhu cầu năng lượng hàng ngày (TDEE) '
          'cho người trưởng thành khỏe mạnh.',
    ),
    ScientificReference(
      title: 'How Much Sleep Do I Need? — Sleep Duration Recommendations by Age',
      organization: 'Centers for Disease Control and Prevention (CDC)',
      url: 'https://www.cdc.gov/sleep/about/index.html',
      summary:
          'Khuyến nghị thời lượng ngủ tiêu chuẩn theo độ tuổi cho trẻ em, thanh thiếu niên, '
          'người trưởng thành và người cao tuổi.',
    ),
    ScientificReference(
      title: 'Tháp dinh dưỡng hợp lý & Khuyến nghị lối sống lành mạnh cho người Việt Nam',
      organization: 'Bộ Y tế Việt Nam / Viện Dinh dưỡng Quốc gia',
      url: 'https://viendinhduong.vn/',
      summary:
          'Hướng dẫn tham khảo về khẩu phần ăn cân đối, uống đủ nước và sinh hoạt điều độ '
          'phù hợp thể trạng người Việt.',
    ),
  ];
}
