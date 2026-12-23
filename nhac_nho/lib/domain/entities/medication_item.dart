// Entity thuần Dart đại diện cho thuốc / thực phẩm bổ sung cá nhân.

import 'reminder.dart';

enum MedicationForm {
  tablet('Viên nén'),
  capsule('Viên nang'),
  syrup('Siro / Dung dịch'),
  powder('Gói bột'),
  drops('Thuốc nhỏ'),
  topical('Thuốc bôi ngoài');

  const MedicationForm(this.displayName);
  final String displayName;

  static MedicationForm fromString(String? value) {
    return MedicationForm.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MedicationForm.tablet,
    );
  }
}

enum MedicationMealTiming {
  beforeMeal30m('Trước ăn 30 phút', 'TRƯỚC ĂN 30 PHÚT'),
  withMeal('Uống trong bữa ăn', 'TRONG BỮA ĂN'),
  afterMeal30m('Sau ăn 30 phút', 'SAU ĂN 30 PHÚT'),
  emptyStomach('Lúc đói (Sáng sớm)', 'LÚC ĐÓI SÁNG SỚM'),
  beforeSleep('Trước khi đi ngủ', 'TRƯỚC KHI NGỦ'),
  fixedTime('Giờ cố định', 'GIỜ CỐ ĐỊNH');

  const MedicationMealTiming(this.displayName, this.shortBadge);
  final String displayName;
  final String shortBadge;

  static MedicationMealTiming fromString(String? value) {
    return MedicationMealTiming.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MedicationMealTiming.afterMeal30m,
    );
  }
}

enum PillColor {
  white(0xFFF8FAFC, 'Viên trắng'),
  coral(0xFFE87A64, 'Viên hồng cam'),
  amber(0xFFF59E0B, 'Viên vàng hổ phách'),
  mint(0xFF34D399, 'Viên xanh bạc hà'),
  sky(0xFF38BDF8, 'Viên xanh dương'),
  lavender(0xFFA78BFA, 'Viên tím nhạt');

  const PillColor(this.colorValue, this.label);
  final int colorValue;
  final String label;

  static PillColor fromString(String? value) {
    return PillColor.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PillColor.white,
    );
  }
}

class MedicationItem {
  const MedicationItem({
    this.id,
    required this.name,
    required this.dosageText,
    this.form = MedicationForm.tablet,
    this.pillColor = PillColor.white,
    this.mealTiming = MedicationMealTiming.afterMeal30m,
    required this.hour,
    required this.minute,
    this.repeat = RepeatType.daily,
    this.weekdaysMask = 0,
    this.mealSlotsMask = 1,
    this.durationDays,
    this.remainingDoses,
    this.lowStockThreshold = 5,
    this.doctorNote,
    this.requiresAdultConfirm = false,
    this.enabled = true,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String dosageText;
  final MedicationForm form;
  final PillColor pillColor;
  final MedicationMealTiming mealTiming;
  final int hour;
  final int minute;
  final RepeatType repeat;

  /// Bit 0 = Thứ 2 .. Bit 6 = Chủ nhật.
  final int weekdaysMask;

  /// Bitmask cho các cử uống thuốc trong ngày khi neo theo bữa ăn:
  /// bit 0 (1) = Sáng, bit 1 (2) = Trưa, bit 2 (4) = Tối.
  final int mealSlotsMask;

  /// Null nghĩa là uống duy trì lâu dài (không giới hạn số ngày).
  final int? durationDays;

  /// Số liều còn lại trong hộp (null nếu không theo dõi tồn kho).
  final int? remainingDoses;

  /// Ngưỡng cảnh báo sắp hết thuốc (mặc định 5 liều).
  final int lowStockThreshold;
  final String? doctorNote;

  /// Bật cho trẻ nhỏ để nhắc cần phụ huynh xác nhận khi uống thuốc.
  final bool requiresAdultConfirm;
  final bool enabled;
  final String createdAt;

  bool get isLowStock =>
      remainingDoses != null && remainingDoses! <= lowStockThreshold;

  /// Danh sách chỉ số cử uống trong ngày đã sắp xếp (0=Sáng, 1=Trưa, 2=Tối).
  /// Nếu [mealSlotsMask] == 0 thì mặc định fallback về `[0]`.
  List<int> get activeSlotIndices {
    final indices = <int>[];
    if ((mealSlotsMask & 1) != 0) indices.add(0);
    if ((mealSlotsMask & 2) != 0) indices.add(1);
    if ((mealSlotsMask & 4) != 0) indices.add(2);
    return indices.isEmpty ? const [0] : indices;
  }

  MedicationItem copyWith({
    int? id,
    bool clearId = false,
    String? name,
    String? dosageText,
    MedicationForm? form,
    PillColor? pillColor,
    MedicationMealTiming? mealTiming,
    int? hour,
    int? minute,
    RepeatType? repeat,
    int? weekdaysMask,
    int? mealSlotsMask,
    int? durationDays,
    bool clearDurationDays = false,
    int? remainingDoses,
    bool clearRemainingDoses = false,
    int? lowStockThreshold,
    String? doctorNote,
    bool clearDoctorNote = false,
    bool? requiresAdultConfirm,
    bool? enabled,
    String? createdAt,
  }) {
    return MedicationItem(
      id: clearId ? null : (id ?? this.id),
      name: name ?? this.name,
      dosageText: dosageText ?? this.dosageText,
      form: form ?? this.form,
      pillColor: pillColor ?? this.pillColor,
      mealTiming: mealTiming ?? this.mealTiming,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      repeat: repeat ?? this.repeat,
      weekdaysMask: weekdaysMask ?? this.weekdaysMask,
      mealSlotsMask: mealSlotsMask ?? this.mealSlotsMask,
      durationDays:
          clearDurationDays ? null : (durationDays ?? this.durationDays),
      remainingDoses:
          clearRemainingDoses ? null : (remainingDoses ?? this.remainingDoses),
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      doctorNote: clearDoctorNote ? null : (doctorNote ?? this.doctorNote),
      requiresAdultConfirm: requiresAdultConfirm ?? this.requiresAdultConfirm,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'dosageText': dosageText,
      'form': form.name,
      'pillColor': pillColor.name,
      'mealTiming': mealTiming.name,
      'hour': hour,
      'minute': minute,
      'repeat': repeat.name,
      'weekdaysMask': weekdaysMask,
      'mealSlotsMask': mealSlotsMask,
      'durationDays': durationDays,
      'remainingDoses': remainingDoses,
      'lowStockThreshold': lowStockThreshold,
      'doctorNote': doctorNote,
      'requiresAdultConfirm': requiresAdultConfirm ? 1 : 0,
      'enabled': enabled ? 1 : 0,
      'createdAt': createdAt,
    };
  }

  factory MedicationItem.fromMap(Map<String, Object?> map) {
    final hour = map['hour'] as int;
    final rawMask = map['mealSlotsMask'] as int?;
    final mealSlotsMask = rawMask ?? (hour >= 16 ? 4 : (hour >= 11 ? 2 : 1));
    return MedicationItem(
      id: map['id'] as int?,
      name: map['name'] as String,
      dosageText: map['dosageText'] as String,
      form: MedicationForm.fromString(map['form'] as String?),
      pillColor: PillColor.fromString(map['pillColor'] as String?),
      mealTiming: MedicationMealTiming.fromString(map['mealTiming'] as String?),
      hour: hour,
      minute: map['minute'] as int,
      repeat: RepeatType.fromString(map['repeat'] as String? ?? 'daily'),
      weekdaysMask: map['weekdaysMask'] as int? ?? 0,
      mealSlotsMask: mealSlotsMask,
      durationDays: map['durationDays'] as int?,
      remainingDoses: map['remainingDoses'] as int?,
      lowStockThreshold: map['lowStockThreshold'] as int? ?? 5,
      doctorNote: map['doctorNote'] as String?,
      requiresAdultConfirm: (map['requiresAdultConfirm'] as int? ?? 0) == 1,
      enabled: (map['enabled'] as int? ?? 1) == 1,
      createdAt: map['createdAt'] as String,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MedicationItem &&
        other.id == id &&
        other.name == name &&
        other.dosageText == dosageText &&
        other.form == form &&
        other.pillColor == pillColor &&
        other.mealTiming == mealTiming &&
        other.hour == hour &&
        other.minute == minute &&
        other.repeat == repeat &&
        other.weekdaysMask == weekdaysMask &&
        other.mealSlotsMask == mealSlotsMask &&
        other.durationDays == durationDays &&
        other.remainingDoses == remainingDoses &&
        other.lowStockThreshold == lowStockThreshold &&
        other.doctorNote == doctorNote &&
        other.requiresAdultConfirm == requiresAdultConfirm &&
        other.enabled == enabled &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        dosageText,
        form,
        pillColor,
        mealTiming,
        hour,
        minute,
        repeat,
        weekdaysMask,
        mealSlotsMask,
        durationDays,
        remainingDoses,
        lowStockThreshold,
        doctorNote,
        requiresAdultConfirm,
        enabled,
        createdAt,
      );
}
