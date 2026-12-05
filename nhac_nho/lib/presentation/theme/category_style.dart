// Màu sắc đạt chuẩn WCAG AA/AAA, icon và nhãn tiếng Việt cho 5 loại nhắc nhở.

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/reminder.dart';

class CategoryVisual {
  const CategoryVisual({
    required this.label,
    required this.icon,
    required this.foregroundColor,
    required this.containerColor,
  });

  final String label;
  final IconData icon;
  final Color foregroundColor;
  final Color containerColor;
}

class CategoryStyle {
  const CategoryStyle._();

  static CategoryVisual of(
    ReminderCategory category,
    Brightness brightness, {
    bool highContrast = false,
  }) {
    final isDark = brightness == Brightness.dark;
    switch (category) {
      case ReminderCategory.task:
        return CategoryVisual(
          label: 'Công việc',
          icon: LucideIcons.briefcase,
          foregroundColor: highContrast
              ? (isDark ? const Color(0xFFA7F3D0) : const Color(0xFF1F4D26))
              : (isDark ? const Color(0xFF93B88E) : const Color(0xFF42663F)),
          containerColor:
              isDark ? const Color(0xFF223024) : const Color(0xFFE4EFE2),
        );
      case ReminderCategory.meal:
        return CategoryVisual(
          label: 'Ăn uống',
          icon: LucideIcons.utensils,
          foregroundColor: highContrast
              ? (isDark ? const Color(0xFFFDE68A) : const Color(0xFF6E4306))
              : (isDark ? const Color(0xFFE0B45A) : const Color(0xFF8F6615)),
          containerColor:
              isDark ? const Color(0xFF332A18) : const Color(0xFFFBF3DC),
        );
      case ReminderCategory.hydration:
        return CategoryVisual(
          label: 'Uống nước & Nghỉ',
          icon: LucideIcons.droplets,
          foregroundColor: highContrast
              ? (isDark ? const Color(0xFF93C5FD) : const Color(0xFF164761))
              : (isDark ? const Color(0xFF83B7CF) : const Color(0xFF366278)),
          containerColor:
              isDark ? const Color(0xFF1B2C36) : const Color(0xFFE6F1F6),
        );
      case ReminderCategory.sleep:
        return CategoryVisual(
          label: 'Giấc ngủ',
          icon: LucideIcons.moon,
          foregroundColor: highContrast
              ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF2E226B))
              : (isDark ? const Color(0xFFA79EE3) : const Color(0xFF53488C)),
          containerColor:
              isDark ? const Color(0xFF26213F) : const Color(0xFFEEEAF8),
        );
      case ReminderCategory.medication:
        return CategoryVisual(
          label: 'Uống thuốc',
          icon: LucideIcons.pill,
          foregroundColor: highContrast
              ? (isDark ? const Color(0xFFFFB4B0) : const Color(0xFF8F1D19))
              : (isDark ? const Color(0xFFF08A85) : const Color(0xFFB83E3A)),
          containerColor:
              isDark ? const Color(0xFF3B1F21) : const Color(0xFFFCE8E7),
        );
    }
  }
}
