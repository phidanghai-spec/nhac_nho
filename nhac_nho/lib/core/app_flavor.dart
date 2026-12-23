// Cấu hình flavor của ứng dụng (full vs meds_only).

class AppFlavor {
  const AppFlavor._();

  static const String raw = String.fromEnvironment(
    'APP_FLAVOR',
    defaultValue: 'full',
  );

  static bool get isMedsOnly => raw == 'meds_only';

  static String get appTitle => isMedsOnly ? 'Nhắc Thuốc' : 'Nhắc Nhở';
}
