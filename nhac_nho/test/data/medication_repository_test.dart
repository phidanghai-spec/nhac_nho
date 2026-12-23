// Unit test cho MedicationRepository và quá trình nâng cấp SQLite v1 -> v2.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nhac_nho/data/db/app_database.dart';
import 'package:nhac_nho/data/medication_repository_impl.dart';
import 'package:nhac_nho/data/reminder_repository_impl.dart';
import 'package:nhac_nho/domain/entities/medication_item.dart';
import 'package:nhac_nho/domain/entities/reminder.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('MedicationRepositoryImpl CRUD & stock', () {
    late AppDatabase appDatabase;
    late MedicationRepositoryImpl repository;

    setUp(() async {
      appDatabase = AppDatabase(
        factory: databaseFactoryFfi,
        dbPath: inMemoryDatabasePath,
      );
      repository = MedicationRepositoryImpl(appDatabase);
    });

    tearDown(() async {
      await appDatabase.close();
    });

    MedicationItem buildMed({
      String name = 'Amlodipine 5mg',
      String dosageText = '1 viên',
      int hour = 7,
      int minute = 30,
      int? remainingDoses = 10,
    }) {
      return MedicationItem(
        name: name,
        dosageText: dosageText,
        form: MedicationForm.tablet,
        pillColor: PillColor.coral,
        mealTiming: MedicationMealTiming.afterMeal30m,
        hour: hour,
        minute: minute,
        remainingDoses: remainingDoses,
        lowStockThreshold: 5,
        doctorNote: 'Uống đều mỗi sáng',
        createdAt: '2026-11-18T06:00:00.000Z',
      );
    }

    test('thêm, đọc, cập nhật và xóa thuốc trong tủ thuốc', () async {
      final id = await repository.insert(buildMed());
      expect(id, greaterThan(0));

      final fetched = await repository.getById(id);
      expect(fetched, isNotNull);
      expect(fetched!.name, 'Amlodipine 5mg');
      expect(fetched.pillColor, PillColor.coral);
      expect(fetched.remainingDoses, 10);

      final updated = fetched.copyWith(
        dosageText: '1/2 viên',
        requiresAdultConfirm: true,
        enabled: false,
      );
      await repository.update(updated);

      final afterUpdate = await repository.getById(id);
      expect(afterUpdate!.dosageText, '1/2 viên');
      expect(afterUpdate.requiresAdultConfirm, isTrue);
      expect(afterUpdate.enabled, isFalse);

      expect(await repository.getAll(), hasLength(1));

      await repository.delete(id);
      expect(await repository.getById(id), isNull);
      expect(await repository.getAll(), isEmpty);
    });

    test('adjustStock trừ liều, nạp thêm và không bị âm', () async {
      final id = await repository.insert(buildMed(remainingDoses: 2));

      await repository.adjustStock(id, -1);
      expect((await repository.getById(id))!.remainingDoses, 1);

      // Trừ quá số liều hiện có sẽ kẹp ở 0
      await repository.adjustStock(id, -5);
      expect((await repository.getById(id))!.remainingDoses, 0);

      // Nạp thêm 30 liều
      await repository.adjustStock(id, 30);
      expect((await repository.getById(id))!.remainingDoses, 30);
    });

    test('adjustStock bỏ qua an toàn khi remainingDoses là null', () async {
      final id = await repository.insert(buildMed(remainingDoses: null));
      await repository.adjustStock(id, -1);
      expect((await repository.getById(id))!.remainingDoses, isNull);
    });
  });

  group('SQLite Migration v1 -> v2', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('nhac_nho_migration_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('nâng cấp từ schema v1 lên v2 giữ nguyên nhắc nhở cũ và thêm bảng medications', () async {
      final dbPath = p.join(tempDir.path, 'legacy_v1.db');

      // 1. Tạo DB chuẩn schema v1 và chèn dữ liệu cũ
      final legacyDb = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE reminders (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                note TEXT,
                category TEXT NOT NULL,
                isRoutine INTEGER NOT NULL DEFAULT 0,
                priority INTEGER NOT NULL DEFAULT 2,
                hour INTEGER NOT NULL,
                minute INTEGER NOT NULL,
                repeat TEXT NOT NULL,
                intervalMinutes INTEGER,
                endHour INTEGER,
                endMinute INTEGER,
                weekdaysMask INTEGER NOT NULL DEFAULT 0,
                date TEXT,
                enabled INTEGER NOT NULL DEFAULT 1,
                createdAt TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE completion_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                reminderId INTEGER NOT NULL,
                date TEXT NOT NULL,
                status TEXT NOT NULL,
                completedAt TEXT NOT NULL,
                UNIQUE(reminderId, date),
                FOREIGN KEY(reminderId) REFERENCES reminders(id) ON DELETE CASCADE
              )
            ''');
          },
        ),
      );

      await legacyDb.insert('reminders', {
        'title': 'Bữa sáng cũ từ v1',
        'note': 'Trứng và bánh mì',
        'category': 'meal',
        'isRoutine': 1,
        'priority': 2,
        'hour': 7,
        'minute': 0,
        'repeat': 'daily',
        'weekdaysMask': 0,
        'enabled': 1,
        'createdAt': '2026-10-01T07:00:00.000Z',
      });
      await legacyDb.close();

      // 2. Mở lại bằng AppDatabase (v2) để kích hoạt onUpgrade
      final upgradedDb = AppDatabase(
        factory: databaseFactoryFfi,
        dbPath: dbPath,
      );
      final reminderRepo = ReminderRepositoryImpl(upgradedDb);
      final medRepo = MedicationRepositoryImpl(upgradedDb);

      try {
        final existingReminders = await reminderRepo.getAllReminders();
        expect(existingReminders, hasLength(1));
        expect(existingReminders.first.title, 'Bữa sáng cũ từ v1');
        expect(existingReminders.first.medicationId, isNull);
        expect(existingReminders.first.mealTiming, isNull);

        // 3. Ghi dữ liệu mới dùng bảng medications và cột medicationId/mealTiming trên reminders
        final medId = await medRepo.insert(
          const MedicationItem(
            name: 'Vitamin C',
            dosageText: '1 viên',
            hour: 7,
            minute: 30,
            remainingDoses: 20,
            createdAt: '2026-11-18T06:00:00.000Z',
          ),
        );
        expect(medId, greaterThan(0));

        final remId = await reminderRepo.insertReminder(
          Reminder(
            title: 'Uống thuốc: Vitamin C',
            category: ReminderCategory.medication,
            isRoutine: true,
            priority: 1,
            hour: 7,
            minute: 30,
            repeat: RepeatType.daily,
            medicationId: medId,
            mealTiming: MedicationMealTiming.afterMeal30m.name,
            createdAt: '2026-11-18T06:00:00.000Z',
          ),
        );
        final savedReminder = await reminderRepo.getReminderById(remId);
        expect(savedReminder, isNotNull);
        expect(savedReminder!.medicationId, medId);
        expect(savedReminder.mealTiming, MedicationMealTiming.afterMeal30m.name);
      } finally {
        await upgradedDb.close();
      }
    });

    test('nâng cấp từ schema v2 lên v3 giữ nguyên thuốc cũ và thêm cột mealSlotsMask', () async {
      final dbPath = p.join(tempDir.path, 'legacy_v2.db');

      final legacyV2Db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE reminders (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                note TEXT,
                category TEXT NOT NULL,
                isRoutine INTEGER NOT NULL DEFAULT 0,
                priority INTEGER NOT NULL DEFAULT 2,
                hour INTEGER NOT NULL,
                minute INTEGER NOT NULL,
                repeat TEXT NOT NULL,
                intervalMinutes INTEGER,
                endHour INTEGER,
                endMinute INTEGER,
                weekdaysMask INTEGER NOT NULL DEFAULT 0,
                date TEXT,
                enabled INTEGER NOT NULL DEFAULT 1,
                createdAt TEXT NOT NULL,
                medicationId INTEGER,
                mealTiming TEXT
              )
            ''');
            await db.execute('''
              CREATE TABLE completion_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                reminderId INTEGER NOT NULL,
                date TEXT NOT NULL,
                status TEXT NOT NULL,
                completedAt TEXT NOT NULL,
                UNIQUE(reminderId, date),
                FOREIGN KEY(reminderId) REFERENCES reminders(id) ON DELETE CASCADE
              )
            ''');
            await db.execute('''
              CREATE TABLE medications (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                dosageText TEXT NOT NULL,
                form TEXT NOT NULL,
                pillColor TEXT NOT NULL,
                mealTiming TEXT NOT NULL,
                hour INTEGER NOT NULL,
                minute INTEGER NOT NULL,
                repeat TEXT NOT NULL,
                weekdaysMask INTEGER NOT NULL DEFAULT 0,
                durationDays INTEGER,
                remainingDoses INTEGER,
                lowStockThreshold INTEGER NOT NULL DEFAULT 5,
                doctorNote TEXT,
                requiresAdultConfirm INTEGER NOT NULL DEFAULT 0,
                enabled INTEGER NOT NULL DEFAULT 1,
                createdAt TEXT NOT NULL
              )
            ''');
          },
        ),
      );

      await legacyV2Db.insert('medications', {
        'name': 'Metformin 500mg',
        'dosageText': '1 viên',
        'form': 'tablet',
        'pillColor': 'white',
        'mealTiming': 'afterMeal30m',
        'hour': 7,
        'minute': 30,
        'repeat': 'daily',
        'weekdaysMask': 0,
        'lowStockThreshold': 5,
        'requiresAdultConfirm': 0,
        'enabled': 1,
        'createdAt': '2026-11-01T06:00:00.000Z',
      });
      await legacyV2Db.close();

      final upgradedDb = AppDatabase(
        factory: databaseFactoryFfi,
        dbPath: dbPath,
      );
      final medRepo = MedicationRepositoryImpl(upgradedDb);

      try {
        final existingMeds = await medRepo.getAll();
        expect(existingMeds, hasLength(1));
        expect(existingMeds.first.name, 'Metformin 500mg');
        expect(existingMeds.first.mealSlotsMask, 1);

        final multiDoseId = await medRepo.insert(
          const MedicationItem(
            name: 'Amlodipin',
            dosageText: '1 viên',
            hour: 7,
            minute: 30,
            mealSlotsMask: 5,
            createdAt: '2026-11-18T06:00:00.000Z',
          ),
        );
        final savedMulti = await medRepo.getById(multiDoseId);
        expect(savedMulti, isNotNull);
        expect(savedMulti!.mealSlotsMask, 5);
      } finally {
        await upgradedDb.close();
      }
    });
  });
}
