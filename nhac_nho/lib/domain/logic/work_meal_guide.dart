// Logic thuần Dart cung cấp 4 bộ lịch mẫu (Presets) và tích hợp lịch sinh hoạt cá nhân hóa.

import '../entities/body_profile.dart';
import '../entities/medication_item.dart';
import '../entities/preset_profile.dart';
import '../entities/reminder.dart';
import '../entities/user_settings.dart';
import 'body_nutrition_analyzer.dart';
import 'sleep_planner.dart';

class WorkMealGuide {
  const WorkMealGuide._();

  static List<PresetProfile> getAllPresets({String? createdAt}) {
    final stamp = createdAt ?? '2026-11-17T06:00:00.000Z';
    return [
      officeCoderPreset(createdAt: stamp),
      studentPreset(createdAt: stamp),
      freelancerPreset(createdAt: stamp),
      modelAestheticPreset(createdAt: stamp),
      homemakerParentPreset(createdAt: stamp),
      activeWorkerPreset(createdAt: stamp),
      seniorHealthPreset(createdAt: stamp),
      kidsPrimaryPreset(createdAt: stamp),
      kidsTeenPreset(createdAt: stamp),
    ];
  }

  static PresetProfile getPreset(PresetId id, {String? createdAt}) {
    final stamp = createdAt ?? '2026-11-17T06:00:00.000Z';
    return switch (id) {
      PresetId.officeCoder => officeCoderPreset(createdAt: stamp),
      PresetId.student => studentPreset(createdAt: stamp),
      PresetId.freelancer => freelancerPreset(createdAt: stamp),
      PresetId.modelAesthetic => modelAestheticPreset(createdAt: stamp),
      PresetId.homemakerParent => homemakerParentPreset(createdAt: stamp),
      PresetId.activeWorker => activeWorkerPreset(createdAt: stamp),
      PresetId.seniorHealth => seniorHealthPreset(createdAt: stamp),
      PresetId.kidsPrimary => kidsPrimaryPreset(createdAt: stamp),
      PresetId.kidsTeen => kidsTeenPreset(createdAt: stamp),
    };
  }

  static PresetProfile officeCoderPreset({required String createdAt}) {
    const settings = UserSettings(
      selectedPreset: 'office_coder',
      wakeTime: '06:30',
      sleepHours: 7.5,
      fallAsleepBufferMin: 15,
      breakfastTime: '07:00',
      lunchTime: '12:00',
      afternoonSnackTime: '16:00',
      dinnerTime: '18:30',
      dinnerCutoffHours: 3.0,
      caffeineCutoffHours: 8.0,
      windDownMin: 45,
      waterIntervalMin: 90,
    );

    return PresetProfile(
      id: PresetId.officeCoder,
      name: PresetId.officeCoder.displayName,
      description:
          'Deep Work buổi sáng 08:30, nghỉ mắt & uống nước mỗi 90 phút, Power Nap 20 phút, Rule of 3 buổi tối.',
      defaultSettings: settings,
      reminders: [
        _r(
          title: 'Uống nước ấm sau khi thức dậy',
          note:
              'Uống 200–300ml nước ấm ngay sau khi thức để bù nước và kích hoạt tiêu hóa.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 6,
          minute: 35,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa sáng giàu đạm & tinh bột chậm',
          note:
              'Trứng, yến mạch, bánh mì nguyên cám, khoai lang hoặc phở ít béo thêm rau; hạn chế đồ ngọt tinh luyện.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 7,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Deep Work: Code / Việc trọng tâm (MIT)',
          note:
              'Đỉnh tập trung buổi sáng (50p làm – 10p nghỉ): giải quyết 1–2 việc khó và quan trọng nhất.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 8,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Nghỉ mắt 20-20-20 & Uống nước',
          note:
              'Uống 150–200ml nước, đứng dậy vươn vai và nhìn xa 6 mét để bảo vệ mắt.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 8,
          minute: 30,
          repeat: RepeatType.interval,
          intervalMinutes: 90,
          endHour: 20,
          endMinute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa trưa chuẩn đĩa ăn 2:1:1',
          note:
              '1/2 rau xanh củ quả, 1/4 đạm nạc (cá, ức gà, đậu phụ), 1/4 tinh bột vừa phải để tránh lờ đờ.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 12,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ngủ trưa ngắn (Power Nap 20 phút)',
          note:
              'Chợp mắt 15–20 phút để khôi phục sự tỉnh táo mà không bị đau đầu.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 13,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Shallow Work: Email, họp & việc nhẹ',
          note:
              'Xử lý email, trao đổi nhóm, rà soát công việc tồn đọng trong ngày.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 2,
          hour: 14,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ngừng Caffeine (Cà phê / Trà đậm)',
          note:
              'Ngừng caffeine 8 giờ trước khi ngủ để không làm giảm giấc ngủ sâu ban đêm.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 14,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa phụ chiều tỉnh táo',
          note:
              '1 hũ sữa chua không đường, 1 nắm hạt (hạnh nhân, óc chó) hoặc táo/ổi.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 16,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Tập thể dục / Vận động thể chất',
          note:
              'Đi bộ nhanh, chạy bộ, gym hoặc giãn cơ 30–45 phút khi thân nhiệt đạt tối ưu.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 2,
          hour: 17,
          minute: 15,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa tối nhẹ bụng, dễ tiêu',
          note:
              'Ưu tiên cá, rau luộc/canh ấm, đậu phụ, ít cơm; tránh đồ chiên rán nhiều dầu mỡ.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 18,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ngừng ăn tối & đồ ăn vặt',
          note:
              'Kết thúc ăn 3 giờ trước khi ngủ để dạ dày nghỉ ngơi, chống trào ngược.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 19,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Học code / Đọc tài liệu buổi tối',
          note: 'Học kỹ năng mới nhẹ nhàng hoặc đọc sách chuyên môn.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 3,
          hour: 20,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Lên 3 việc quan trọng cho ngày mai (Rule of 3)',
          note:
              'Viết ra tối đa 3 việc ưu tiên cho ngày mai để giải phóng tâm trí trước khi ngủ.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 2,
          hour: 21,
          minute: 15,
          createdAt: createdAt,
        ),
        _r(
          title: 'Chuẩn bị đi ngủ (Giảm ánh sáng xanh)',
          note:
              '45 phút trước ngủ: Tắt máy tính/điện thoại, giãn cơ nhẹ hoặc đọc sách giấy.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 22,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi ngủ đúng giờ',
          note: 'Lên giường đi ngủ lúc 22:45 để đủ chu kỳ giấc ngủ 7.5 giờ.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 22,
          minute: 45,
          createdAt: createdAt,
        ),
      ],
    );
  }

  static PresetProfile studentPreset({required String createdAt}) {
    const settings = UserSettings(
      selectedPreset: 'student',
      wakeTime: '06:00',
      sleepHours: 8.0,
      fallAsleepBufferMin: 15,
      breakfastTime: '06:30',
      lunchTime: '11:45',
      afternoonSnackTime: '15:30',
      dinnerTime: '18:30',
      dinnerCutoffHours: 3.0,
      caffeineCutoffHours: 8.0,
      windDownMin: 45,
      waterIntervalMin: 120,
    );

    return PresetProfile(
      id: PresetId.student,
      name: PresetId.student.displayName,
      description:
          'Thức 06:00, học ca sáng 07:30, tự học chiều 14:00, ôn bài tối 19:45 và ngủ đủ 8 giờ lúc 22:30.',
      defaultSettings: settings,
      reminders: [
        _r(
          title: 'Uống nước ấm & Đón nắng sáng',
          note: 'Uống 250ml nước ấm giúp tỉnh táo nhanh trước khi ăn sáng.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 6,
          minute: 5,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa sáng đủ năng lượng đi học',
          note:
              'Trứng, bánh mì nguyên cám, xôi/khoai lang kèm sữa hoặc bún ít béo thêm rau.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 6,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ca học sáng / Môn chính (MIT)',
          note:
              'Tập trung cao độ môn học chính; nghỉ ngắn 5–10 phút giữa các tiết.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 7,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Uống nước định kỳ mỗi 120 phút',
          note: 'Uống 180–200ml nước để não bộ tập trung tốt khi học.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 8,
          minute: 0,
          repeat: RepeatType.interval,
          intervalMinutes: 120,
          endHour: 20,
          endMinute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa trưa cân bằng dinh dưỡng',
          note: '1/2 rau củ, 1/4 đạm (thịt, cá, trứng, đậu phụ), 1/4 cơm vừa phải.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 11,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ngủ trưa phục hồi 20 phút',
          note: 'Chợp mắt ngắn giúp tiếp thu bài buổi chiều hiệu quả hơn.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 12,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Tự học / Làm bài tập buổi chiều',
          note: 'Làm bài tập về nhà và thực hành các môn theo kế hoạch.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 14,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa phụ chiều chống đói',
          note: 'Sữa chua, trái cây ít ngọt hoặc một nắm hạt.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 15,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Thể thao / Giải trí vận động',
          note: 'Chạy bộ, cầu lông, đá bóng hoặc đạp xe 30–45 phút.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 2,
          hour: 17,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa tối cùng gia đình',
          note: 'Ăn vừa đủ, ưu tiên rau xanh, canh ấm và đạm dễ tiêu.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 18,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ôn bài tối & Chuẩn bị sách vở ngày mai',
          note: 'Tổng hợp lại kiến thức trong ngày và soạn sẵn cặp/đồ dùng.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 2,
          hour: 19,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Chuẩn bị đi ngủ',
          note: 'Rời điện thoại 45 phút trước giờ ngủ để ngủ sâu giấc.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 21,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi ngủ đúng giờ',
          note: 'Ngủ lúc 22:30 để đảm bảo đủ 8 giờ phục hồi trí nhớ.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 22,
          minute: 30,
          createdAt: createdAt,
        ),
      ],
    );
  }

  static PresetProfile freelancerPreset({required String createdAt}) {
    const settings = UserSettings(
      selectedPreset: 'freelancer',
      wakeTime: '07:00',
      sleepHours: 7.5,
      fallAsleepBufferMin: 15,
      breakfastTime: '07:30',
      lunchTime: '12:30',
      afternoonSnackTime: '16:00',
      dinnerTime: '19:00',
      dinnerCutoffHours: 3.0,
      caffeineCutoffHours: 8.0,
      windDownMin: 45,
      waterIntervalMin: 105,
    );

    return PresetProfile(
      id: PresetId.freelancer,
      name: PresetId.freelancer.displayName,
      description:
          'Khởi động linh hoạt 07:00, 3 việc quan trọng nhất (MIT) lúc 09:00, xử lý khách hàng buổi chiều và ngủ 23:15.',
      defaultSettings: settings,
      reminders: [
        _r(
          title: 'Uống nước ấm khởi động ngày mới',
          note: 'Uống 250ml nước ấm ngay sau khi thức giấc lúc 07:00.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 7,
          minute: 5,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa sáng giữ ổn định đường huyết',
          note: 'Yến mạch, trứng, bơ, bánh mì nguyên cám; tránh bỏ bữa sáng.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 7,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: '3 Việc quan trọng nhất (MIT Deep Work)',
          note:
              'Tắt thông báo mạng xã hội, hoàn thành các hạng mục tạo giá trị cao nhất.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 9,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Uống nước & Giãn cơ giữa giờ',
          note: 'Uống 180–200ml nước và đứng lên vận động nhẹ 3 phút.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 9,
          minute: 0,
          repeat: RepeatType.interval,
          intervalMinutes: 105,
          endHour: 20,
          endMinute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa trưa cân bằng dinh dưỡng',
          note: '1/2 rau xanh, 1/4 đạm nạc, 1/4 tinh bột chậm.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 12,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Xử lý khách hàng & Việc nhẹ (Shallow Work)',
          note: 'Trả lời tin nhắn, họp online, gửi báo giá/tiến độ.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 2,
          hour: 14,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ngừng Caffeine',
          note: 'Ngừng cà phê và trà đậm trước 15:15 để không khó ngủ.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 15,
          minute: 15,
          createdAt: createdAt,
        ),
        _r(
          title: 'Vận động giải tỏa căng thẳng',
          note: 'Tập thể dục, đi bộ hoặc gym 40 phút để tách biệt giờ làm và giờ nghỉ.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 2,
          hour: 17,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa tối nhẹ nhàng',
          note: 'Ăn đủ rau, đạm dễ tiêu, hạn chế ăn muộn khi chạy deadline.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 19,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Tổng kết thu/chi & Lịch ngày mai',
          note: 'Ghi chú tiến độ công việc, thu chi và chốt 3 việc cho ngày mai.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 3,
          hour: 21,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Chuẩn bị đi ngủ',
          note: 'Ngừng làm việc và rời màn hình trước ngủ 45 phút.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 22,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi ngủ đúng giờ',
          note: 'Ngủ lúc 23:15 để duy trì sức khỏe bền bỉ.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 23,
          minute: 15,
          createdAt: createdAt,
        ),
      ],
    );
  }

  static PresetProfile seniorHealthPreset({required String createdAt}) {
    const settings = UserSettings(
      selectedPreset: 'senior_health',
      wakeTime: '05:30',
      sleepHours: 7.5,
      fallAsleepBufferMin: 15,
      breakfastTime: '06:30',
      lunchTime: '11:30',
      afternoonSnackTime: '15:30',
      dinnerTime: '18:00',
      dinnerCutoffHours: 3.5,
      caffeineCutoffHours: 8.0,
      windDownMin: 45,
      waterIntervalMin: 120,
      personaMode: ExperiencePersona.seniorEasy,
    );

    return PresetProfile(
      id: PresetId.seniorHealth,
      name: PresetId.seniorHealth.displayName,
      description:
          'Nhịp sinh hoạt điều độ: thức 05:30, ăn nhẹ dễ tiêu, đo huyết áp/uống thuốc sáng, đi bộ chiều và ngủ sớm 21:30.',
      defaultSettings: settings,
      reminders: [
        _r(
          title: 'Uống nước ấm & Vận động khớp nhẹ nhàng',
          note: 'Uống 200ml nước ấm, xoay khớp cổ tay, cổ chân và hít thở sâu.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 5,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa sáng thanh đạm, ấm bụng',
          note:
              'Cháo yến mạch, phở/bún nước trong ít béo, trứng luộc hoặc khoai lang mềm.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 6,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Uống thuốc sáng & Đo huyết áp',
          note:
              '[SAU ĂN 30 PHÚT] Kiểm tra huyết áp và uống thuốc sáng theo hướng dẫn bác sĩ.',
          category: ReminderCategory.medication,
          isRoutine: true,
          priority: 1,
          hour: 7,
          minute: 0,
          mealTiming: MedicationMealTiming.afterMeal30m.name,
          createdAt: createdAt,
        ),
        _r(
          title: 'Uống nước đều trong ngày (Ngừng sau 19:30)',
          note:
              'Uống từng ngụm nhỏ 150ml; hạn chế uống nhiều nước buổi tối để tránh tiểu đêm.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 8,
          minute: 0,
          repeat: RepeatType.interval,
          intervalMinutes: 120,
          endHour: 19,
          endMinute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đọc báo / Chăm cây / Thư giãn buổi sáng',
          note: 'Hoạt động nhẹ giúp tinh thần vui vẻ, minh mẫn.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 3,
          hour: 9,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa trưa mềm, dễ tiêu & ít muối',
          note: 'Ưu tiên cá, đậu phụ, rau củ luộc mềm, canh ấm; giảm đồ mặn và mỡ.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 11,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Nghỉ trưa thư giãn 20–30 phút',
          note: 'Nằm nghỉ nhẹ nhàng giúp ổn định tim mạch buổi chiều.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 12,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi bộ chiều nhẹ nhàng',
          note: 'Đi bộ 20–30 phút nơi thoáng mát, hít thở đều.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 2,
          hour: 16,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa tối sớm, thanh đạm',
          note: 'Ăn nhẹ, ít dầu mỡ, kết thúc sớm trước giờ ngủ ít nhất 3 giờ.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 18,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ngâm chân nước ấm & Thư giãn trước ngủ',
          note: 'Ngâm chân nước ấm 10–15 phút giúp lưu thông máu và dễ ngủ.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 20,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi ngủ đúng giờ',
          note: 'Lên giường đi ngủ lúc 21:30 trong phòng yên tĩnh.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 21,
          minute: 30,
          createdAt: createdAt,
        ),
      ],
    );
  }

  static PresetProfile modelAestheticPreset({required String createdAt}) {
    const settings = UserSettings(
      selectedPreset: 'model_aesthetic',
      wakeTime: '06:30',
      sleepHours: 8.0,
      fallAsleepBufferMin: 15,
      breakfastTime: '07:00',
      lunchTime: '11:45',
      afternoonSnackTime: '15:30',
      dinnerTime: '18:00',
      dinnerCutoffHours: 3.5,
      caffeineCutoffHours: 8.0,
      windDownMin: 45,
      waterIntervalMin: 75,
    );

    return PresetProfile(
      id: PresetId.modelAesthetic,
      name: PresetId.modelAesthetic.displayName,
      description:
          'Ưu tiên thực đơn chống tích nước/đầy hơi, tập tạo dáng/pilates sáng và ngủ đủ 8h giữ sắc vóc.',
      defaultSettings: settings,
      reminders: [
        _r(
          title: 'Uống nước ấm & Giãn cơ sáng',
          note: 'Uống 250ml nước ấm giảm phù nề buổi sáng và giãn cơ 10 phút.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 6,
          minute: 35,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa sáng nhẹ bụng, ít muối',
          note:
              'Món gợi ý: 🥚 3 Lòng trắng + 1 Trứng · 🥒 Dưa leo · 🫐 Quả mọng\nGiàu đạm, ít natri giúp gương mặt gọn nét trước giờ làm việc.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 7,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Lịch tập luyện / Tạo dáng / Chuẩn bị sự kiện',
          note: 'Tập trung form dáng, cardio nhẹ hoặc chuẩn bị trang phục.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 9,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Uống nước đều đặn giữ ẩm da',
          note: 'Uống 180–200ml nước mỗi 75 phút, hạn chế nước ngọt có ga.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 8,
          minute: 0,
          repeat: RepeatType.interval,
          intervalMinutes: 75,
          endHour: 19,
          endMinute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa trưa sạch, chống đầy hơi',
          note:
              'Món gợi ý: 🍗 150g Ức gà hấp gừng · 🥗 Măng tây / Rau luộc · 🍠 1/2 Khoai\nKhông dầu mỡ, tránh đồ sinh khí trước sự kiện chiều.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 11,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa phụ chiều nhẹ',
          note:
              'Món gợi ý: 🥒 Dưa leo & cần tây · 🥛 Sữa chua không đường\nGiữ tỉnh táo mà không nặng bụng.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 15,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa tối nhạt muối, dễ tiêu',
          note:
              'Món gợi ý: 🐟 Cá hấp gừng · 🥬 Rau cải luộc nhạt · 🥣 Canh bí đao\nKết thúc sớm để sáng hôm sau không phù nề.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 18,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Chăm sóc da & Chuẩn bị ngủ',
          note: 'Rời màn hình trước ngủ 45 phút, thư giãn cơ mặt và cổ.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 21,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi ngủ đúng giờ (Đủ 8 tiếng)',
          note: 'Ngủ lúc 22:15 giúp phục hồi da và giữ năng lượng rạng rỡ.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 22,
          minute: 15,
          createdAt: createdAt,
        ),
      ],
    );
  }

  static PresetProfile homemakerParentPreset({required String createdAt}) {
    const settings = UserSettings(
      selectedPreset: 'homemaker_parent',
      wakeTime: '06:00',
      sleepHours: 7.5,
      fallAsleepBufferMin: 15,
      breakfastTime: '07:00',
      lunchTime: '11:45',
      afternoonSnackTime: '15:30',
      dinnerTime: '18:30',
      dinnerCutoffHours: 3.0,
      caffeineCutoffHours: 8.0,
      windDownMin: 45,
      waterIntervalMin: 105,
    );

    return PresetProfile(
      id: PresetId.homemakerParent,
      name: PresetId.homemakerParent.displayName,
      description:
          'Nhịp gia đình: đưa đón con, đi chợ nấu cơm nhà, nghỉ trưa hồi sức và nhắc uống nước giữa lúc bận việc nhà.',
      defaultSettings: settings,
      reminders: [
        _r(
          title: 'Uống nước ấm & Chuẩn bị bữa sáng gia đình',
          note: 'Uống 250ml nước ấm trước khi bắt đầu việc nhà.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 6,
          minute: 5,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa sáng gọn nhẹ đủ chất',
          note:
              'Món gợi ý: 🥚 2 Trứng ốp la · 🥖 Bánh mì nguyên cám · 🍅 Cà chua\nĂn đủ đạm để không mệt giữa buổi.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 7,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi chợ / Mua thực phẩm & Việc trọng tâm sáng',
          note: 'Hoàn thành việc cần ra ngoài hoặc dọn dẹp chính khi trời mát.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 8,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Uống nước & Nghỉ tay 5 phút',
          note: 'Nhắc nhẹ mỗi 105 phút để không quên uống nước khi chăm gia đình.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 8,
          minute: 0,
          repeat: RepeatType.interval,
          intervalMinutes: 105,
          endHour: 20,
          endMinute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa trưa cơm nhà cân bằng',
          note:
              'Món gợi ý: 🐟 Cá kho nhạt · 🥬 Rau củ luộc · 🍚 Cơm vừa phải\nTránh ăn vội hoặc ăn đồ thừa nguội lạnh.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 11,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Nghỉ trưa hồi sức 25 phút',
          note: 'Chợp mắt ngắn giúp giảm đau lưng và giữ tinh thần thoải mái.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 12,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đón con / Chuẩn bị bữa tối gia đình',
          note: 'Sắp xếp khung chiều ổn định, kết hợp đi bộ nhẹ.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 2,
          hour: 16,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa tối ấm áp, dễ tiêu',
          note:
              'Món gợi ý: 🍲 Canh rau thịt băm · 🧈 Đậu phụ · 🍚 Ít cơm\nKết thúc bữa tối trước ngủ 3 giờ.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 18,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Thư giãn & Đi ngủ đúng giờ',
          note: 'Giãn cơ vai gáy 10 phút và đi ngủ lúc 22:15.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 22,
          minute: 15,
          createdAt: createdAt,
        ),
      ],
    );
  }

  static PresetProfile activeWorkerPreset({required String createdAt}) {
    const settings = UserSettings(
      selectedPreset: 'active_worker',
      wakeTime: '05:45',
      sleepHours: 7.5,
      fallAsleepBufferMin: 15,
      breakfastTime: '06:15',
      lunchTime: '11:45',
      afternoonSnackTime: '15:30',
      dinnerTime: '18:30',
      dinnerCutoffHours: 3.0,
      caffeineCutoffHours: 8.0,
      windDownMin: 45,
      waterIntervalMin: 75,
    );

    return PresetProfile(
      id: PresetId.activeWorker,
      name: PresetId.activeWorker.displayName,
      description:
          'Dành cho tài xế, giao hàng, kỹ thuật viên: thực đơn bền sức, bù nước thường xuyên mỗi 75p và giãn cơ chống mỏi.',
      defaultSettings: settings,
      reminders: [
        _r(
          title: 'Uống nước ấm & Kiểm tra hành trang',
          note: 'Uống 300ml nước trước khi lên đường/vào ca.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 5,
          minute: 50,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa sáng bền sức',
          note:
              'Món gợi ý: 🍜 Phở / Bún ít mỡ · 🥚 1 Trứng chần · 🥬 Thêm rau\nĐủ năng lượng 4–5 giờ di chuyển liên tục.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 6,
          minute: 15,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ca làm việc sáng (Tập trung an toàn)',
          note: 'Ưu tiên các chuyến/đầu việc quan trọng buổi sáng.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 7,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bù nước & Vận động vai gáy (Mỗi 75p)',
          note: 'Uống 200ml nước, xoay cổ vai lưng tránh đau cột sống.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 7,
          minute: 30,
          repeat: RepeatType.interval,
          intervalMinutes: 75,
          endHour: 19,
          endMinute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa trưa nạp sức & Nghỉ ngắn',
          note:
              'Món gợi ý: 🍗 Cơm thịt nạc / Đùi gà bỏ da · 🥬 Canh rau · 🍚 1.5 chén cơm\nNghỉ mắt 15–20 phút trước ca chiều.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 11,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa phụ chống tụt đường huyết',
          note:
              'Món gợi ý: 🍌 1 Quả chuối · 🥜 1 nắm lạc rang\nNhanh gọn, tiện mang theo khi di chuyển.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 15,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa tối phục hồi cơ bắp',
          note:
              'Món gợi ý: 🐟 Cá / Thịt rim nhạt · 🥬 Rau luộc · 🥣 Canh ấm\nĂn đủ chất, hạn chế rượu bia để ngủ sâu.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 18,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi ngủ đúng giờ',
          note: 'Lên giường lúc 22:00 để tỉnh táo và an toàn cho ngày mai.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 22,
          minute: 0,
          createdAt: createdAt,
        ),
      ],
    );
  }

  static PresetProfile kidsPrimaryPreset({required String createdAt}) {
    const settings = UserSettings(
      selectedPreset: 'kids_primary',
      wakeTime: '06:30',
      sleepHours: 10.0,
      fallAsleepBufferMin: 15,
      breakfastTime: '07:00',
      lunchTime: '11:30',
      afternoonSnackTime: '15:30',
      dinnerTime: '18:00',
      dinnerCutoffHours: 2.5,
      caffeineCutoffHours: 10.0,
      windDownMin: 30,
      waterIntervalMin: 120,
      personaMode: ExperiencePersona.kidsFun,
    );

    return PresetProfile(
      id: PresetId.kidsPrimary,
      name: PresetId.kidsPrimary.displayName,
      description:
          'Nhịp sinh hoạt vui khỏe cho bé 6–11 tuổi: ăn sáng đủ chất, uống vitamin cùng ba mẹ, vận động chiều và ngủ sớm 20:15 đủ 10 giờ.',
      defaultSettings: settings,
      reminders: [
        _r(
          title: 'Đánh răng & Uống ly nước ấm buổi sáng',
          note: 'Uống 150ml nước ấm giúp bé tỉnh táo và sẵn sàng đi học.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 6,
          minute: 35,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa sáng cao lớn & thông minh',
          note:
              'Trứng, bánh mì/cháo thịt băm hoặc phở ít béo kèm ly sữa tươi không đường.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 7,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Uống Vitamin D3 / Bổ sung sáng (cùng ba mẹ)',
          note:
              '[SAU ĂN 30 PHÚT] 1 liều theo hướng dẫn · Cần người lớn xác nhận trước khi uống.',
          category: ReminderCategory.medication,
          isRoutine: true,
          priority: 1,
          hour: 7,
          minute: 30,
          mealTiming: MedicationMealTiming.afterMeal30m.name,
          createdAt: createdAt,
        ),
        _r(
          title: 'Uống nước đều trong ngày',
          note: 'Nhắc bé uống 150ml nước mỗi 2 tiếng để giữ năng lượng học tập.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 9,
          minute: 0,
          repeat: RepeatType.interval,
          intervalMinutes: 120,
          endHour: 19,
          endMinute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa trưa đủ rau & đạm',
          note: 'Ăn đủ rau củ, cá/thịt/trứng và cơm vừa sức để chiều học tốt.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 11,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa phụ chiều khỏe mạnh',
          note: 'Sữa chua, trái cây tươi (chuối, táo) hoặc bánh ngũ cốc ít đường.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 15,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Chơi thể thao / Vận động ngoài trời',
          note: 'Đạp xe, nhảy dây, bơi hoặc chơi ngoài sân 30–45 phút.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 2,
          hour: 16,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa tối ấm áp cùng gia đình',
          note: 'Ăn chậm nhai kỹ, đủ rau xanh và canh ấm.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 18,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Làm bài tập & Soạn cặp cho ngày mai',
          note: 'Hoàn thành bài tập về nhà và cất gọn sách vở, đồng phục.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 19,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đọc truyện & Chuẩn bị đi ngủ',
          note: 'Tắt TV/máy tính bảng, đánh răng và đọc truyện tranh cùng ba mẹ.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 19,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi ngủ đúng giờ (Đủ 10 tiếng)',
          note: 'Ngủ sớm lúc 20:15 giúp cơ thể phát triển chiều cao và trí nhớ.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 20,
          minute: 15,
          createdAt: createdAt,
        ),
      ],
    );
  }

  static PresetProfile kidsTeenPreset({required String createdAt}) {
    const settings = UserSettings(
      selectedPreset: 'kids_teen',
      wakeTime: '06:00',
      sleepHours: 9.0,
      fallAsleepBufferMin: 15,
      breakfastTime: '06:30',
      lunchTime: '11:45',
      afternoonSnackTime: '15:45',
      dinnerTime: '18:30',
      dinnerCutoffHours: 3.0,
      caffeineCutoffHours: 9.0,
      windDownMin: 45,
      waterIntervalMin: 120,
      personaMode: ExperiencePersona.standard,
    );

    return PresetProfile(
      id: PresetId.kidsTeen,
      name: PresetId.kidsTeen.displayName,
      description:
          'Dành cho thiếu niên 12–15 tuổi: tự lập học tập, dinh dưỡng tăng trưởng tuổi dậy thì, thể thao chiều và ngủ đủ 9 giờ lúc 20:45.',
      defaultSettings: settings,
      reminders: [
        _r(
          title: 'Uống nước ấm & Khởi động sáng',
          note: 'Uống 200ml nước ấm và giãn cơ 5 phút trước khi ăn sáng.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 6,
          minute: 5,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa sáng giàu đạm & canxi',
          note: 'Trứng, bánh mì nguyên cám/xôi/phở kèm sữa ít đường cho tuổi dậy thì.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 6,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Giờ học chính khóa buổi sáng',
          note: 'Tập trung ghi chép bài và hỏi ngay thầy cô khi chưa hiểu.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 7,
          minute: 15,
          createdAt: createdAt,
        ),
        _r(
          title: 'Uống nước định kỳ mỗi 120 phút',
          note: 'Uống 200ml nước, hạn chế trà sữa và nước ngọt có ga.',
          category: ReminderCategory.hydration,
          isRoutine: true,
          hour: 8,
          minute: 30,
          repeat: RepeatType.interval,
          intervalMinutes: 120,
          endHour: 19,
          endMinute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa trưa cân bằng dinh dưỡng',
          note: 'Đủ 4 nhóm chất: rau xanh, thịt/cá/trứng, cơm vừa đủ và canh.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 11,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa phụ chiều nạp năng lượng',
          note: 'Sữa chua, trái cây tươi hoặc hạt dinh dưỡng trước khi vận động.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 15,
          minute: 45,
          createdAt: createdAt,
        ),
        _r(
          title: 'Thể thao phát triển thể chất',
          note: 'Bóng rổ, bơi lội, cầu lông hoặc chạy bộ 40–45 phút.',
          category: ReminderCategory.task,
          isRoutine: true,
          priority: 2,
          hour: 17,
          minute: 0,
          createdAt: createdAt,
        ),
        _r(
          title: 'Bữa tối cùng gia đình',
          note: 'Ăn vừa đủ, ưu tiên cá, rau xanh và hạn chế đồ chiên rán.',
          category: ReminderCategory.meal,
          isRoutine: true,
          hour: 18,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Tự học buổi tối & Soạn bài ngày mai',
          note: 'Hoàn thành bài tập, ôn lại kiến thức trọng tâm trong 60 phút.',
          category: ReminderCategory.task,
          isRoutine: false,
          priority: 1,
          hour: 19,
          minute: 30,
          createdAt: createdAt,
        ),
        _r(
          title: 'Ngừng màn hình & Thư giãn trước ngủ',
          note: 'Rời điện thoại 45 phút trước giờ ngủ để ngủ sâu và tăng chiều cao.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 20,
          minute: 15,
          createdAt: createdAt,
        ),
        _r(
          title: 'Đi ngủ đúng giờ (Đủ 9 tiếng)',
          note: 'Lên giường lúc 20:45 để phục hồi trí não và thể chất.',
          category: ReminderCategory.sleep,
          isRoutine: true,
          hour: 20,
          minute: 45,
          createdAt: createdAt,
        ),
      ],
    );
  }

  /// Sinh danh sách nhắc cá nhân hóa (Ăn, Uống nước, Ngủ) từ [UserSettings] & [BodyProfile].
  static List<Reminder> buildPersonalizedRoutineReminders({
    required UserSettings settings,
    required BodyProfile profile,
    String? createdAt,
  }) {
    final stamp = createdAt ?? DateTime.now().toIso8601String();
    final wake = ClockTime.parse(settings.wakeTime);
    final breakfast = ClockTime.parse(settings.breakfastTime);
    final lunch = ClockTime.parse(settings.lunchTime);
    final afternoonSnack = ClockTime.parse(settings.afternoonSnackTime);
    final dinner = ClockTime.parse(settings.dinnerTime);

    final initialSleep = SleepPlanner.calculate(
      wakeTime: wake,
      sleepHours: settings.sleepHours,
      fallAsleepBufferMin: settings.fallAsleepBufferMin,
      dinnerCutoffHours: settings.dinnerCutoffHours,
      caffeineCutoffHours: settings.caffeineCutoffHours,
      windDownMin: settings.windDownMin,
      dinnerTime: dinner,
    );

    final plan = BodyNutritionAnalyzer.analyze(
      profile,
      wakeTime: wake,
      bedtime: initialSleep.bedtime,
      breakfastTime: breakfast,
      lunchTime: lunch,
      afternoonSnackTime: afternoonSnack,
      dinnerTime: dinner,
    );

    final sleep = SleepPlanner.calculate(
      wakeTime: wake,
      sleepHours: settings.sleepHours,
      fallAsleepBufferMin: settings.fallAsleepBufferMin,
      dinnerCutoffHours: plan.recommendedDinnerCutoffHours,
      caffeineCutoffHours: plan.recommendedCaffeineCutoffHours,
      windDownMin: settings.windDownMin,
      dinnerTime: dinner,
    );

    final list = <Reminder>[];

    for (final meal in plan.mealScheduleRecommendations) {
      list.add(
        _r(
          title: meal.title,
          note: meal.foodAdvice,
          category: meal.category,
          isRoutine: true,
          hour: meal.hour,
          minute: meal.minute,
          createdAt: stamp,
        ),
      );
    }

    list.add(
      _r(
        title: 'Uống nước định kỳ (${plan.dailyWaterMl}ml/ngày)',
        note:
            'Uống ~220ml mỗi ${plan.waterIntervalMin} phút trong khung '
            '${ClockTime(plan.waterStartHour, plan.waterStartMinute).format24h()}–'
            '${ClockTime(plan.waterEndHour, plan.waterEndMinute).format24h()}.',
        category: ReminderCategory.hydration,
        isRoutine: true,
        hour: plan.waterStartHour,
        minute: plan.waterStartMinute,
        repeat: RepeatType.interval,
        intervalMinutes: plan.waterIntervalMin,
        endHour: plan.waterEndHour,
        endMinute: plan.waterEndMinute,
        createdAt: stamp,
      ),
    );

    list.addAll([
      _r(
        title: 'Ngừng Caffeine',
        note:
            'Ngừng cà phê, trà đậm và nước tăng lực ${plan.recommendedCaffeineCutoffHours.toStringAsFixed(0)} giờ trước khi ngủ.',
        category: ReminderCategory.hydration,
        isRoutine: true,
        hour: sleep.caffeineCutoff.hour,
        minute: sleep.caffeineCutoff.minute,
        createdAt: stamp,
      ),
      _r(
        title: 'Ngừng ăn tối & đồ ăn vặt',
        note:
            'Kết thúc ăn ${plan.recommendedDinnerCutoffHours.toStringAsFixed(1)} giờ trước ngủ để dạ dày nghỉ ngơi.',
        category: ReminderCategory.sleep,
        isRoutine: true,
        hour: sleep.dinnerStop.hour,
        minute: sleep.dinnerStop.minute,
        createdAt: stamp,
      ),
      _r(
        title: 'Chuẩn bị đi ngủ',
        note: plan.sleepAdviceNote,
        category: ReminderCategory.sleep,
        isRoutine: true,
        hour: sleep.windDown.hour,
        minute: sleep.windDown.minute,
        createdAt: stamp,
      ),
      _r(
        title: 'Đi ngủ đúng giờ',
        note:
            'Mục tiêu ngủ ${settings.sleepHours} giờ, dậy lúc ${wake.format24h()}.',
        category: ReminderCategory.sleep,
        isRoutine: true,
        hour: sleep.bedtime.hour,
        minute: sleep.bedtime.minute,
        createdAt: stamp,
      ),
    ]);

    return list;
  }

  static Reminder _r({
    required String title,
    required String note,
    required ReminderCategory category,
    required bool isRoutine,
    int priority = 2,
    required int hour,
    required int minute,
    RepeatType repeat = RepeatType.daily,
    int? intervalMinutes,
    int? endHour,
    int? endMinute,
    String? mealTiming,
    required String createdAt,
  }) {
    return Reminder(
      title: title,
      note: note,
      category: category,
      isRoutine: isRoutine,
      priority: priority,
      hour: hour,
      minute: minute,
      repeat: repeat,
      intervalMinutes: intervalMinutes,
      endHour: endHour,
      endMinute: endMinute,
      enabled: true,
      createdAt: createdAt,
      mealTiming: mealTiming,
    );
  }
}
