// Điểm khởi chạy ứng dụng Nhắc Nhở.

import 'dart:convert';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'application/providers.dart';
import 'core/app_flavor.dart';
import 'core/constants.dart';
import 'data/auth_repository_impl.dart';
import 'data/notification_scheduler_impl.dart';
import 'data/web_preview_repositories.dart';
import 'domain/entities/user_settings.dart';
import 'presentation/router.dart';
import 'presentation/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('vi');

  final prefs = await SharedPreferences.getInstance();
  final String initialLocation;
  if (AppFlavor.isMedsOnly) {
    if (!prefs.containsKey(StorageKeys.userSettings)) {
      await prefs.setString(
        StorageKeys.userSettings,
        jsonEncode(
          const UserSettings(personaMode: ExperiencePersona.seniorEasy).toMap(),
        ),
      );
    }
    initialLocation = '/meds-today';
  } else {
    final authRepo = AuthRepositoryImpl(prefs);
    final currentAccount = await authRepo.getCurrentAccount();
    initialLocation = currentAccount == null
        ? '/auth'
        : (!currentAccount.hasCompletedProfileSetup ? '/onboarding' : '/home');
  }

  final scheduler =
      kIsWeb ? NoopWebNotificationScheduler() : NotificationSchedulerImpl();
  await scheduler.init();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        if (kIsWeb) ...[
          reminderRepositoryProvider.overrideWithValue(
            InMemoryReminderRepository(),
          ),
          medicationRepositoryProvider.overrideWithValue(
            InMemoryMedicationRepository(),
          ),
        ],
      ],
      child: NhacNhoApp(initialLocation: initialLocation),
    ),
  );
}

class NhacNhoApp extends ConsumerStatefulWidget {
  const NhacNhoApp({
    super.key,
    this.initialLocation = '/home',
  });

  final String initialLocation;

  @override
  ConsumerState<NhacNhoApp> createState() => _NhacNhoAppState();
}

class _NhacNhoAppState extends ConsumerState<NhacNhoApp>
    with WidgetsBindingObserver {
  late final _router = createAppRouter(
    initialLocation: widget.initialLocation,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() async {
      await ref.read(reminderControllerProvider.future);
      await ref.read(reminderControllerProvider.notifier).rescheduleAll();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(reminderControllerProvider.notifier).rescheduleAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final persona = ref.watch(userSettingsProvider).value?.personaMode ??
        (AppFlavor.isMedsOnly
            ? ExperiencePersona.seniorEasy
            : ExperiencePersona.standard);
    final highContrast = MediaQuery.highContrastOf(context);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return MaterialApp.router(
          title: AppFlavor.appTitle,
          debugShowCheckedModeBanner: false,
          themeMode: themeMode,
          theme: AppTheme.light(
            dynamicScheme: lightDynamic,
            highContrast: highContrast,
            persona: persona,
          ),
          darkTheme: AppTheme.dark(
            dynamicScheme: darkDynamic,
            highContrast: highContrast,
            persona: persona,
          ),
          routerConfig: _router,
        );
      },
    );
  }
}
