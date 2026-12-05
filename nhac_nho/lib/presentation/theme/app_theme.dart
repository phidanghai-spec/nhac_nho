// Chủ đề Warm Editorial Linen / Warm Charcoal Plum, BentoPalette và Typography theo 3 lứa tuổi.

import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/user_settings.dart';

/// Bảng màu ngữ nghĩa cho các khối Bento theo chế độ sáng/tối và độ tuổi.
@immutable
class BentoPalette extends ThemeExtension<BentoPalette> {
  const BentoPalette({
    required this.surfaceBase,
    required this.surfaceCard,
    required this.cardBorder,
    required this.bentoTodo,
    required this.bentoCalendar,
    required this.bentoHabits,
    required this.bentoNotes,
    required this.bentoGoals,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.accentSage,
    required this.accentSageSoft,
    required this.accentCoral,
    required this.accentCoralSoft,
    required this.accentBlue,
    required this.accentBlueSoft,
    required this.accentButter,
    required this.accentButterSoft,
    required this.accentIndigo,
    required this.accentIndigoSoft,
  });

  final Color surfaceBase;
  final Color surfaceCard;
  final Color cardBorder;
  final Color bentoTodo;
  final Color bentoCalendar;
  final Color bentoHabits;
  final Color bentoNotes;
  final Color bentoGoals;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color accentSage;
  final Color accentSageSoft;
  final Color accentCoral;
  final Color accentCoralSoft;
  final Color accentBlue;
  final Color accentBlueSoft;
  final Color accentButter;
  final Color accentButterSoft;
  final Color accentIndigo;
  final Color accentIndigoSoft;

  static BentoPalette of(
    BuildContext context, {
    ExperiencePersona? persona,
  }) {
    final theme = Theme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    if (persona != null) {
      return forTheme(
        brightness: theme.brightness,
        persona: persona,
        highContrast: highContrast,
      );
    }
    return theme.extension<BentoPalette>() ??
        forTheme(
          brightness: theme.brightness,
          persona: ExperiencePersona.standard,
          highContrast: highContrast,
        );
  }

  static BentoPalette forTheme({
    required Brightness brightness,
    ExperiencePersona persona = ExperiencePersona.standard,
    bool highContrast = false,
  }) {
    final isDark = brightness == Brightness.dark;

    if (highContrast || persona == ExperiencePersona.seniorEasy) {
      if (isDark) {
        return const BentoPalette(
          surfaceBase: Color(0xFF0E0D12),
          surfaceCard: Color(0xFF1A1821),
          cardBorder: Color(0xFF6B6578),
          bentoTodo: Color(0xFF1F1C27),
          bentoCalendar: Color(0xFF2D1E22),
          bentoHabits: Color(0xFF192820),
          bentoNotes: Color(0xFF231F29),
          bentoGoals: Color(0xFF1C2026),
          inkPrimary: Color(0xFFFFFFFF),
          inkSecondary: Color(0xFFE4E0EA),
          accentSage: Color(0xFF8FD694),
          accentSageSoft: Color(0xFF1E3A24),
          accentCoral: Color(0xFFFF9B96),
          accentCoralSoft: Color(0xFF4A1D1B),
          accentBlue: Color(0xFF8AD4F5),
          accentBlueSoft: Color(0xFF173545),
          accentButter: Color(0xFFFCD34D),
          accentButterSoft: Color(0xFF42310E),
          accentIndigo: Color(0xFFC4B5FD),
          accentIndigoSoft: Color(0xFF29214A),
        );
      }
      return const BentoPalette(
        surfaceBase: Color(0xFFFCFBF9),
        surfaceCard: Color(0xFFFFFFFF),
        cardBorder: Color(0xFF7B7385),
        bentoTodo: Color(0xFFF6F2ED),
        bentoCalendar: Color(0xFFF2DFDB),
        bentoHabits: Color(0xFFDCE7DC),
        bentoNotes: Color(0xFFF9F4EE),
        bentoGoals: Color(0xFFEFEFF2),
        inkPrimary: Color(0xFF140E21),
        inkSecondary: Color(0xFF332B42),
        accentSage: Color(0xFF2B5930),
        accentSageSoft: Color(0xFFD7ECD9),
        accentCoral: Color(0xFF9E1F1B),
        accentCoralSoft: Color(0xFFFCE4E3),
        accentBlue: Color(0xFF1B4F6B),
        accentBlueSoft: Color(0xFFDDEFF8),
        accentButter: Color(0xFF7A520A),
        accentButterSoft: Color(0xFFFCF0CF),
        accentIndigo: Color(0xFF352873),
        accentIndigoSoft: Color(0xFFE7E2FA),
      );
    }

    if (persona == ExperiencePersona.kidsFun) {
      if (isDark) {
        return const BentoPalette(
          surfaceBase: Color(0xFF16141F),
          surfaceCard: Color(0xFF221F30),
          cardBorder: Color(0xFF3E3852),
          bentoTodo: Color(0xFF2B2435),
          bentoCalendar: Color(0xFF3A2632),
          bentoHabits: Color(0xFF1E3228),
          bentoNotes: Color(0xFF202E3D),
          bentoGoals: Color(0xFF362B1F),
          inkPrimary: Color(0xFFFFFAF5),
          inkSecondary: Color(0xFFD4CCE3),
          accentSage: Color(0xFF6EE7B7),
          accentSageSoft: Color(0xFF1C3B2E),
          accentCoral: Color(0xFFFB7185),
          accentCoralSoft: Color(0xFF471E2A),
          accentBlue: Color(0xFF60A5FA),
          accentBlueSoft: Color(0xFF1B314E),
          accentButter: Color(0xFFFBBF24),
          accentButterSoft: Color(0xFF453414),
          accentIndigo: Color(0xFFA78BFA),
          accentIndigoSoft: Color(0xFF2E2252),
        );
      }
      return const BentoPalette(
        surfaceBase: Color(0xFFFFFBF5),
        surfaceCard: Color(0xFFFFFFFF),
        cardBorder: Color(0xFFEFDFCE),
        bentoTodo: Color(0xFFFFE8D6),
        bentoCalendar: Color(0xFFFADCE8),
        bentoHabits: Color(0xFFD8F3DC),
        bentoNotes: Color(0xFFD8EEFF),
        bentoGoals: Color(0xFFFFF3C4),
        inkPrimary: Color(0xFF2B2142),
        inkSecondary: Color(0xFF5A4E6E),
        accentSage: Color(0xFF2E8B57),
        accentSageSoft: Color(0xFFD8F3DC),
        accentCoral: Color(0xFFD94F6A),
        accentCoralSoft: Color(0xFFFADCE8),
        accentBlue: Color(0xFF2563EB),
        accentBlueSoft: Color(0xFFD8EEFF),
        accentButter: Color(0xFFB4690E),
        accentButterSoft: Color(0xFFFFF3C4),
        accentIndigo: Color(0xFF6D28D9),
        accentIndigoSoft: Color(0xFFEDE9FE),
      );
    }

    // Standard: Warm Editorial Linen (Light) & Warm Charcoal Plum (Dark)
    if (isDark) {
      return const BentoPalette(
        surfaceBase: Color(0xFF16141A),
        surfaceCard: Color(0xFF211E27),
        cardBorder: Color(0xFF35303F),
        bentoTodo: Color(0xFF26222C),
        bentoCalendar: Color(0xFF34272A),
        bentoHabits: Color(0xFF212C26),
        bentoNotes: Color(0xFF292530),
        bentoGoals: Color(0xFF24232B),
        inkPrimary: Color(0xFFF5F1EC),
        inkSecondary: Color(0xFFC4BCCB),
        accentSage: Color(0xFF93B88E),
        accentSageSoft: Color(0xFF243326),
        accentCoral: Color(0xFFF08A85),
        accentCoralSoft: Color(0xFF3D2223),
        accentBlue: Color(0xFF83B7CF),
        accentBlueSoft: Color(0xFF1E303B),
        accentButter: Color(0xFFE0B45A),
        accentButterSoft: Color(0xFF382E19),
        accentIndigo: Color(0xFFA79EE3),
        accentIndigoSoft: Color(0xFF282342),
      );
    }

    return const BentoPalette(
      surfaceBase: Color(0xFFFAF7F4),
      surfaceCard: Color(0xFFFFFFFF),
      cardBorder: Color(0xFFEAE2DA),
      bentoTodo: Color(0xFFF4EFEA),
      bentoCalendar: Color(0xFFEAD3CF),
      bentoHabits: Color(0xFFBCC4BD),
      bentoNotes: Color(0xFFF7F2EE),
      bentoGoals: Color(0xFFF1F1EF),
      inkPrimary: Color(0xFF2D2342),
      inkSecondary: Color(0xFF5C5368),
      accentSage: Color(0xFF6E8F6A),
      accentSageSoft: Color(0xFFDDE8DA),
      accentCoral: Color(0xFFD15B56),
      accentCoralSoft: Color(0xFFFCE8E7),
      accentBlue: Color(0xFF4E7B91),
      accentBlueSoft: Color(0xFFE6F1F6),
      accentButter: Color(0xFFB5892E),
      accentButterSoft: Color(0xFFFBF3DC),
      accentIndigo: Color(0xFF53488C),
      accentIndigoSoft: Color(0xFFEEEAF8),
    );
  }

  @override
  BentoPalette copyWith({
    Color? surfaceBase,
    Color? surfaceCard,
    Color? cardBorder,
    Color? bentoTodo,
    Color? bentoCalendar,
    Color? bentoHabits,
    Color? bentoNotes,
    Color? bentoGoals,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? accentSage,
    Color? accentSageSoft,
    Color? accentCoral,
    Color? accentCoralSoft,
    Color? accentBlue,
    Color? accentBlueSoft,
    Color? accentButter,
    Color? accentButterSoft,
    Color? accentIndigo,
    Color? accentIndigoSoft,
  }) {
    return BentoPalette(
      surfaceBase: surfaceBase ?? this.surfaceBase,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      cardBorder: cardBorder ?? this.cardBorder,
      bentoTodo: bentoTodo ?? this.bentoTodo,
      bentoCalendar: bentoCalendar ?? this.bentoCalendar,
      bentoHabits: bentoHabits ?? this.bentoHabits,
      bentoNotes: bentoNotes ?? this.bentoNotes,
      bentoGoals: bentoGoals ?? this.bentoGoals,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      accentSage: accentSage ?? this.accentSage,
      accentSageSoft: accentSageSoft ?? this.accentSageSoft,
      accentCoral: accentCoral ?? this.accentCoral,
      accentCoralSoft: accentCoralSoft ?? this.accentCoralSoft,
      accentBlue: accentBlue ?? this.accentBlue,
      accentBlueSoft: accentBlueSoft ?? this.accentBlueSoft,
      accentButter: accentButter ?? this.accentButter,
      accentButterSoft: accentButterSoft ?? this.accentButterSoft,
      accentIndigo: accentIndigo ?? this.accentIndigo,
      accentIndigoSoft: accentIndigoSoft ?? this.accentIndigoSoft,
    );
  }

  @override
  BentoPalette lerp(covariant ThemeExtension<BentoPalette>? other, double t) {
    if (other is! BentoPalette) return this;
    return BentoPalette(
      surfaceBase: Color.lerp(surfaceBase, other.surfaceBase, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      bentoTodo: Color.lerp(bentoTodo, other.bentoTodo, t)!,
      bentoCalendar: Color.lerp(bentoCalendar, other.bentoCalendar, t)!,
      bentoHabits: Color.lerp(bentoHabits, other.bentoHabits, t)!,
      bentoNotes: Color.lerp(bentoNotes, other.bentoNotes, t)!,
      bentoGoals: Color.lerp(bentoGoals, other.bentoGoals, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      accentSage: Color.lerp(accentSage, other.accentSage, t)!,
      accentSageSoft: Color.lerp(accentSageSoft, other.accentSageSoft, t)!,
      accentCoral: Color.lerp(accentCoral, other.accentCoral, t)!,
      accentCoralSoft: Color.lerp(accentCoralSoft, other.accentCoralSoft, t)!,
      accentBlue: Color.lerp(accentBlue, other.accentBlue, t)!,
      accentBlueSoft: Color.lerp(accentBlueSoft, other.accentBlueSoft, t)!,
      accentButter: Color.lerp(accentButter, other.accentButter, t)!,
      accentButterSoft: Color.lerp(accentButterSoft, other.accentButterSoft, t)!,
      accentIndigo: Color.lerp(accentIndigo, other.accentIndigo, t)!,
      accentIndigoSoft: Color.lerp(accentIndigoSoft, other.accentIndigoSoft, t)!,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static ThemeData light({
    ColorScheme? dynamicScheme,
    bool highContrast = false,
    ExperiencePersona persona = ExperiencePersona.standard,
  }) {
    final palette = BentoPalette.forTheme(
      brightness: Brightness.light,
      persona: persona,
      highContrast: highContrast,
    );

    if (highContrast) {
      final hcBase = FlexThemeData.light(
        useMaterial3: true,
        colorScheme: ColorScheme.highContrastLight(
          primary: palette.accentSage,
          primaryContainer: palette.accentSageSoft,
          secondary: palette.accentBlue,
          secondaryContainer: palette.accentBlueSoft,
          tertiary: palette.accentCoral,
          tertiaryContainer: palette.accentCoralSoft,
          surface: palette.surfaceCard,
          onSurface: palette.inkPrimary,
        ),
        surface: palette.surfaceCard,
        scaffoldBackground: palette.surfaceBase,
        subThemesData: _subThemes,
      );
      return _finalizeTheme(
        base: hcBase,
        brightness: Brightness.light,
        palette: palette,
        persona: persona,
      );
    }

    final scheme = FlexSchemeColor(
      primary: persona == ExperiencePersona.kidsFun
          ? const Color(0xFF2E8B57)
          : const Color(0xFF52734E), // Sage xanh dịu đạt WCAG AA trên nền trắng
      primaryContainer: palette.accentSageSoft,
      secondary: palette.accentBlue,
      secondaryContainer: palette.accentBlueSoft,
      tertiary: palette.accentCoral,
      tertiaryContainer: palette.accentCoralSoft,
    );

    final base = FlexThemeData.light(
      useMaterial3: true,
      colors: scheme,
      surface: palette.surfaceCard,
      scaffoldBackground: palette.surfaceBase,
      surfaceMode: FlexSurfaceMode.custom,
      subThemesData: _subThemes,
    );

    return _finalizeTheme(
      base: base.copyWith(
        colorScheme: base.colorScheme.copyWith(
          surface: palette.surfaceCard,
          onSurface: palette.inkPrimary,
          onSurfaceVariant: palette.inkSecondary,
          outlineVariant: palette.cardBorder,
        ),
      ),
      brightness: Brightness.light,
      palette: palette,
      persona: persona,
    );
  }

  static ThemeData dark({
    ColorScheme? dynamicScheme,
    bool highContrast = false,
    ExperiencePersona persona = ExperiencePersona.standard,
  }) {
    final palette = BentoPalette.forTheme(
      brightness: Brightness.dark,
      persona: persona,
      highContrast: highContrast,
    );

    if (highContrast) {
      final hcBase = FlexThemeData.dark(
        useMaterial3: true,
        colorScheme: ColorScheme.highContrastDark(
          primary: palette.accentSage,
          primaryContainer: palette.accentSageSoft,
          secondary: palette.accentBlue,
          secondaryContainer: palette.accentBlueSoft,
          tertiary: palette.accentCoral,
          tertiaryContainer: palette.accentCoralSoft,
          surface: palette.surfaceCard,
          onSurface: palette.inkPrimary,
        ),
        surface: palette.surfaceCard,
        scaffoldBackground: palette.surfaceBase,
        subThemesData: _subThemes,
      );
      return _finalizeTheme(
        base: hcBase,
        brightness: Brightness.dark,
        palette: palette,
        persona: persona,
      );
    }

    final base = FlexThemeData.dark(
      useMaterial3: true,
      colors: FlexSchemeColor(
        primary: palette.accentSage,
        primaryContainer: palette.accentSageSoft,
        secondary: palette.accentBlue,
        secondaryContainer: palette.accentBlueSoft,
        tertiary: palette.accentCoral,
        tertiaryContainer: palette.accentCoralSoft,
      ),
      surface: palette.surfaceCard,
      scaffoldBackground: palette.surfaceBase,
      surfaceMode: FlexSurfaceMode.custom,
      subThemesData: _subThemes,
    );

    return _finalizeTheme(
      base: base.copyWith(
        colorScheme: base.colorScheme.copyWith(
          surface: palette.surfaceCard,
          onSurface: palette.inkPrimary,
          onSurfaceVariant: palette.inkSecondary,
          outlineVariant: palette.cardBorder,
        ),
      ),
      brightness: Brightness.dark,
      palette: palette,
      persona: persona,
    );
  }

  static const FlexSubThemesData _subThemes = FlexSubThemesData(
    defaultRadius: 14,
    inputDecoratorRadius: 12,
    cardRadius: 20,
    elevatedButtonRadius: 16,
    filledButtonRadius: 16,
    outlinedButtonRadius: 16,
    chipRadius: 12,
    navigationBarIndicatorOpacity: 0.22,
  );

  static ThemeData _finalizeTheme({
    required ThemeData base,
    required Brightness brightness,
    required BentoPalette palette,
    required ExperiencePersona persona,
  }) {
    final isSenior = persona == ExperiencePersona.seniorEasy;

    final textTheme = GoogleFonts.beVietnamProTextTheme(base.textTheme).copyWith(
      headlineSmall: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 25 : 22,
        fontWeight: FontWeight.w700,
        color: palette.inkPrimary,
        letterSpacing: -0.3,
      ),
      titleLarge: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 23 : 20,
        fontWeight: FontWeight.w700,
        color: palette.inkPrimary,
        letterSpacing: -0.2,
      ),
      titleMedium: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 20 : 17,
        fontWeight: isSenior ? FontWeight.w700 : FontWeight.w600,
        color: palette.inkPrimary,
      ),
      titleSmall: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 18 : 15,
        fontWeight: FontWeight.w700,
        color: palette.inkPrimary,
      ),
      bodyLarge: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 19 : 16,
        fontWeight: isSenior ? FontWeight.w600 : FontWeight.w500,
        color: palette.inkPrimary,
      ),
      bodyMedium: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 18 : 15,
        fontWeight: isSenior ? FontWeight.w500 : FontWeight.w400,
        color: palette.inkPrimary,
      ),
      bodySmall: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 16 : 13.5,
        fontWeight: isSenior ? FontWeight.w500 : FontWeight.w400,
        color: palette.inkSecondary,
      ),
      labelLarge: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 18 : 15,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 16 : 13.5,
        fontWeight: FontWeight.w600,
        color: palette.inkPrimary,
      ),
      labelSmall: GoogleFonts.beVietnamPro(
        fontSize: isSenior ? 14 : 12,
        fontWeight: FontWeight.w600,
        color: palette.inkPrimary,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: palette.surfaceBase,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: palette.surfaceBase,
        foregroundColor: palette.inkPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: GoogleFonts.beVietnamPro(
          fontSize: isSenior ? 23 : 21,
          fontWeight: FontWeight.w700,
          color: palette.inkPrimary,
          letterSpacing: -0.3,
        ),
      ),
      textTheme: textTheme,
      chipTheme: base.chipTheme.copyWith(
        labelStyle: GoogleFonts.beVietnamPro(
          fontSize: isSenior ? 16 : 13.5,
          fontWeight: FontWeight.w600,
          color: palette.inkPrimary,
        ),
        secondaryLabelStyle: GoogleFonts.beVietnamPro(
          fontSize: isSenior ? 16 : 13.5,
          fontWeight: FontWeight.w700,
          color: base.colorScheme.onSecondaryContainer,
        ),
        side: BorderSide(color: palette.cardBorder),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: palette.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: palette.cardBorder,
            width: isSenior ? 1.5 : 1.0,
          ),
        ),
      ),
      navigationBarTheme: base.navigationBarTheme.copyWith(
        backgroundColor: palette.surfaceCard,
        surfaceTintColor: Colors.transparent,
        indicatorColor: palette.accentSageSoft,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.beVietnamPro(
            fontSize: isSenior ? 13 : 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? palette.inkPrimary : palette.inkSecondary,
          );
        }),
      ),
      floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
        elevation: 1.5,
        backgroundColor: base.colorScheme.primary,
        foregroundColor: base.colorScheme.onPrimary,
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      extensions: [palette],
    );
  }
}
