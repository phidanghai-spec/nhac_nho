// Định nghĩa các Riverpod providers kết nối các tầng.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/auth_repository_impl.dart';
import '../data/db/app_database.dart';
import '../data/medication_repository_impl.dart';
import '../data/notification_scheduler_impl.dart';
import '../data/reminder_repository_impl.dart';
import '../data/settings_repository_impl.dart';
import '../domain/entities/body_profile.dart';
import '../domain/entities/completion_log.dart';
import '../domain/entities/medication_item.dart';
import '../domain/entities/reminder.dart';
import '../domain/entities/user_account.dart';
import '../domain/entities/user_settings.dart';
import '../domain/logic/habit_stats_calculator.dart';
import '../domain/logic/medication_planner.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/repositories/medication_repository.dart';
import '../domain/repositories/reminder_repository.dart';
import '../domain/repositories/settings_repository.dart';
import '../domain/services/notification_scheduler.dart';
import 'reminder_controller.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider phải được override trong main.dart');
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepositoryImpl(ref.watch(appDatabaseProvider));
});

final medicationRepositoryProvider = Provider<MedicationRepository>((ref) {
  return MedicationRepositoryImpl(ref.watch(appDatabaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(ref.watch(sharedPreferencesProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(sharedPreferencesProvider));
});

class AuthController extends AsyncNotifier<UserAccount?> {
  @override
  Future<UserAccount?> build() async {
    return ref.watch(authRepositoryProvider).getCurrentAccount();
  }

  Future<AuthResult> register({
    required String displayName,
    required String identifier,
    required String password,
    required ExperiencePersona personaMode,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.register(
      displayName: displayName,
      identifier: identifier,
      password: password,
      personaMode: personaMode,
    );
    if (result.success) {
      state = AsyncData(result.account);
    }
    return result;
  }

  Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.login(
      identifier: identifier,
      password: password,
    );
    if (result.success) {
      state = AsyncData(result.account);
    }
    return result;
  }

  Future<void> completeProfileSetup({
    String? jobTitle,
    ExperiencePersona? personaMode,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final current = state.value ?? await repo.getCurrentAccount();
    if (current == null) return;
    await repo.markProfileSetupCompleted(
      current.id,
      jobTitle: jobTitle,
      personaMode: personaMode,
    );
    state = AsyncData(await repo.getCurrentAccount());
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }

  Future<void> deleteCurrentAccount() async {
    final repo = ref.read(authRepositoryProvider);
    final current = state.value ?? await repo.getCurrentAccount();
    if (current != null) {
      await repo.deleteAccount(current.id);
    }
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, UserAccount?>(
  AuthController.new,
);

final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  return NotificationSchedulerImpl();
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setThemeMode(ThemeMode mode) {
    state = mode;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class UserSettingsController extends AsyncNotifier<UserSettings> {
  @override
  Future<UserSettings> build() async {
    return ref.watch(settingsRepositoryProvider).getUserSettings();
  }

  Future<void> save(UserSettings settings) async {
    await ref.read(settingsRepositoryProvider).saveUserSettings(settings);
    state = AsyncData(settings);
  }
}

final userSettingsProvider =
    AsyncNotifierProvider<UserSettingsController, UserSettings>(
  UserSettingsController.new,
);

class BodyProfileController extends AsyncNotifier<BodyProfile> {
  @override
  Future<BodyProfile> build() async {
    return ref.watch(settingsRepositoryProvider).getBodyProfile();
  }

  Future<void> save(BodyProfile profile) async {
    await ref.read(settingsRepositoryProvider).saveBodyProfile(profile);
    state = AsyncData(profile);
  }
}

final bodyProfileProvider =
    AsyncNotifierProvider<BodyProfileController, BodyProfile>(
  BodyProfileController.new,
);

final reminderControllerProvider =
    AsyncNotifierProvider<ReminderController, ReminderState>(
  ReminderController.new,
);

class MedicationListController extends AsyncNotifier<List<MedicationItem>> {
  @override
  Future<List<MedicationItem>> build() async {
    return ref.watch(medicationRepositoryProvider).getAll();
  }

  Future<int> addMedication(
    MedicationItem item, {
    int slotIndex = 0,
  }) async {
    final medRepo = ref.read(medicationRepositoryProvider);
    final settings = await ref.read(settingsRepositoryProvider).getUserSettings();
    final medId = await medRepo.insert(item);
    final savedItem = item.copyWith(id: medId);

    final linkedReminder = MedicationPlanner.buildReminderFromMedication(
      savedItem,
      settings,
      slotIndex: slotIndex,
    );
    await ref.read(reminderControllerProvider.notifier).addReminder(linkedReminder);
    state = AsyncData(await medRepo.getAll());
    return medId;
  }

  Future<void> updateMedication(
    MedicationItem item, {
    int slotIndex = 0,
  }) async {
    if (item.id == null) {
      throw ArgumentError('MedicationItem id cannot be null on update');
    }
    final medRepo = ref.read(medicationRepositoryProvider);
    final reminderRepo = ref.read(reminderRepositoryProvider);
    final settings = await ref.read(settingsRepositoryProvider).getUserSettings();

    await medRepo.update(item);

    final allReminders = await reminderRepo.getAllReminders();
    Reminder? existingLinked;
    for (final r in allReminders) {
      if (r.medicationId == item.id) {
        existingLinked = r;
        break;
      }
    }

    final builtReminder = MedicationPlanner.buildReminderFromMedication(
      item,
      settings,
      slotIndex: slotIndex,
    );
    final reminderController = ref.read(reminderControllerProvider.notifier);
    if (existingLinked?.id != null) {
      await reminderController.updateReminder(
        builtReminder.copyWith(id: existingLinked!.id),
      );
    } else {
      await reminderController.addReminder(builtReminder);
    }

    state = AsyncData(await medRepo.getAll());
  }

  Future<void> deleteMedication(int id) async {
    final medRepo = ref.read(medicationRepositoryProvider);
    final reminderRepo = ref.read(reminderRepositoryProvider);
    final reminderController = ref.read(reminderControllerProvider.notifier);

    final allReminders = await reminderRepo.getAllReminders();
    for (final r in allReminders) {
      if (r.medicationId == id && r.id != null) {
        await reminderController.deleteReminder(r.id!);
      }
    }

    await medRepo.delete(id);
    state = AsyncData(await medRepo.getAll());
  }

  Future<void> refillStock(int id, int addedDoses) async {
    final medRepo = ref.read(medicationRepositoryProvider);
    await medRepo.adjustStock(id, addedDoses);
    state = AsyncData(await medRepo.getAll());
  }
}

final medicationListProvider =
    AsyncNotifierProvider<MedicationListController, List<MedicationItem>>(
  MedicationListController.new,
);

class SelectedHomeDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void selectDate(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }
}

final selectedHomeDateProvider =
    NotifierProvider<SelectedHomeDateNotifier, DateTime>(
  SelectedHomeDateNotifier.new,
);

class WaterIntakeNotifier extends Notifier<int> {
  static String _keyForToday() {
    final dateKey = HabitStatsCalculator.formatDateKey(DateTime.now());
    return 'water_intake_ml_$dateKey';
  }

  @override
  int build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getInt(_keyForToday()) ?? 0;
  }

  Future<void> addWater(int ml) async {
    final next = (state + ml).clamp(0, 6000);
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_keyForToday(), next);
  }

  Future<void> reset() async {
    state = 0;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_keyForToday(), 0);
  }
}

final waterIntakeMlProvider = NotifierProvider<WaterIntakeNotifier, int>(
  WaterIntakeNotifier.new,
);

final dateCompletionLogsProvider =
    FutureProvider.family<Map<int, CompletionStatus>, String>((ref, dateKey) async {
  // Theo dõi reminderControllerProvider để tự động làm mới khi markStatus chạy.
  ref.watch(reminderControllerProvider);
  final repo = ref.read(reminderRepositoryProvider);
  final logs = await repo.getCompletionLogsByDate(dateKey);
  return {for (final log in logs) log.reminderId: log.status};
});

final pendingNotificationsCountProvider = FutureProvider<int>((ref) async {
  ref.watch(reminderControllerProvider);
  try {
    return await ref.read(notificationSchedulerProvider).getPendingNotificationsCount();
  } catch (_) {
    return 0;
  }
});

final currentTimeProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final yesterdayIncompleteTasksProvider = FutureProvider<List<Reminder>>((ref) async {
  ref.watch(reminderControllerProvider);
  final repo = ref.read(reminderRepositoryProvider);
  final now = ref.read(currentTimeProvider)();
  final yesterday = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
  final yesterdayKey = HabitStatsCalculator.formatDateKey(yesterday);

  final all = await repo.getAllReminders();
  final logs = await repo.getCompletionLogsByDate(yesterdayKey);
  final doneIds = <int>{
    for (final log in logs)
      if (log.status == CompletionStatus.done) log.reminderId,
  };

  return all
      .where(
        (r) =>
            !r.isRoutine &&
            r.category == ReminderCategory.task &&
            r.isScheduledForDate(yesterday) &&
            (r.id == null || !doneIds.contains(r.id)),
      )
      .toList();
});
