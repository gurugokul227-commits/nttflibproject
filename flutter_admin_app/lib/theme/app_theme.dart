import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/app_constants.dart';

class AppTheme {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color scaffoldBg(BuildContext context) =>
      isDark(context) ? AppConstants.darkBgMain : AppConstants.bgLight;

  static Color secondaryBg(BuildContext context) =>
      isDark(context) ? AppConstants.darkBgSecondary : Colors.white;

  static Color cardSurface(BuildContext context) =>
      isDark(context) ? AppConstants.darkCard : AppConstants.cardWhite;

  static Color elevatedSurface(BuildContext context) =>
      isDark(context) ? AppConstants.darkElevated : const Color(0xFFF8FAFC);

  static Color primaryText(BuildContext context) =>
      isDark(context) ? AppConstants.darkTextPrimary : AppConstants.textMain;

  static Color headingText(BuildContext context) =>
      isDark(context) ? AppConstants.darkTextPrimary : AppConstants.textDark;

  static Color secondaryText(BuildContext context) =>
      isDark(context) ? AppConstants.darkTextSecondary : const Color(0xFF64748B);

  static Color mutedText(BuildContext context) =>
      isDark(context) ? AppConstants.darkTextSecondary : AppConstants.textMuted;

  static Color borderSubtle(BuildContext context) =>
      isDark(context) ? AppConstants.darkBorder : const Color(0xFFE2E8F0);

  static Color accentBlue(BuildContext context) =>
      isDark(context) ? AppConstants.darkAccentBlue : AppConstants.royalBlue;

  static Color accentOrange(BuildContext context) =>
      isDark(context) ? AppConstants.darkAccentOrange : AppConstants.accentOrange;

  static Color successText(BuildContext context) =>
      isDark(context) ? AppConstants.darkSuccess : const Color(0xFF15803D);

  static Color successBg(BuildContext context) =>
      isDark(context) ? AppConstants.darkSuccessBg : const Color(0xFFDCFCE7);

  static Color warningText(BuildContext context) =>
      isDark(context) ? AppConstants.darkWarning : const Color(0xFFD97706);

  static Color warningBg(BuildContext context) =>
      isDark(context) ? AppConstants.darkWarningBg : const Color(0xFFFEF3C7);

  static Color errorText(BuildContext context) =>
      isDark(context) ? AppConstants.darkError : const Color(0xFFB91C1C);

  static Color errorBg(BuildContext context) =>
      isDark(context) ? AppConstants.darkErrorBg : const Color(0xFFFEE2E2);

  static TextStyle _textStyle(
    TextStyle? base, {
    required Color color,
    double? fontSize,
    FontWeight? fontWeight,
  }) {
    return (base ?? const TextStyle()).copyWith(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
    );
  }

  static ThemeData get lightTheme {
    final baseTextTheme = ThemeData.light().textTheme.apply(
      fontFamily: GoogleFonts.inter().fontFamily,
      bodyColor: AppConstants.textMain,
      displayColor: AppConstants.textDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppConstants.royalBlue,
        primary: AppConstants.royalBlue,
        secondary: AppConstants.accentOrange,
        surface: AppConstants.cardWhite,
        surfaceContainerHighest: AppConstants.bgLight,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppConstants.bgLight,
      textTheme: baseTextTheme.copyWith(
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          color: AppConstants.textDark,
          fontWeight: FontWeight.w700,
          fontSize: 22,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          color: AppConstants.textMain,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          color: AppConstants.textMain,
          fontSize: 14,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: AppConstants.textDark,
          fontSize: 13,
        ),
        labelLarge: baseTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppConstants.textMain),
        titleTextStyle: TextStyle(
          color: AppConstants.textMain,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
      ),
      cardTheme: CardThemeData(
        color: AppConstants.cardWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE9EDF7), width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppConstants.royalBlue, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppConstants.statusRed, width: 1.5),
        ),
        hintStyle: const TextStyle(color: Color(0xFFA0AEC0), fontSize: 14),
        labelStyle: const TextStyle(color: AppConstants.textMain, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppConstants.royalBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppConstants.royalBlue,
          side: const BorderSide(color: AppConstants.royalBlue, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE2E8F0),
        thickness: 1,
        space: 24,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppConstants.royalBlue,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
    );
  }

  static ThemeData get darkTheme {
    final baseTextTheme = ThemeData.dark().textTheme.apply(
      fontFamily: GoogleFonts.inter().fontFamily,
      bodyColor: AppConstants.darkTextPrimary,
      displayColor: AppConstants.darkTextPrimary,
    );

    const colorScheme = ColorScheme.dark(
      primary: AppConstants.darkAccentBlue,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF172B4D),
      onPrimaryContainer: AppConstants.darkTextPrimary,
      secondary: AppConstants.darkAccentOrange,
      onSecondary: Color(0xFF0B0F14),
      secondaryContainer: Color(0xFF2D2114),
      onSecondaryContainer: AppConstants.darkTextPrimary,
      surface: AppConstants.darkCard,
      onSurface: AppConstants.darkTextPrimary,
      onSurfaceVariant: AppConstants.darkTextSecondary,
      surfaceContainerLowest: AppConstants.darkBgMain,
      surfaceContainerLow: AppConstants.darkBgSecondary,
      surfaceContainer: AppConstants.darkCard,
      surfaceContainerHigh: AppConstants.darkElevated,
      surfaceContainerHighest: AppConstants.darkElevated,
      outline: AppConstants.darkBorder,
      outlineVariant: AppConstants.darkBorder,
      error: AppConstants.darkError,
      onError: Color(0xFF0B0F14),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppConstants.darkBgMain,
      canvasColor: AppConstants.darkBgSecondary,
      cardColor: AppConstants.darkCard,
      dividerColor: AppConstants.darkBorder,
      textTheme: baseTextTheme.copyWith(
        titleLarge: _textStyle(
          baseTextTheme.titleLarge,
          color: AppConstants.darkTextPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 22,
        ),
        titleMedium: _textStyle(
          baseTextTheme.titleMedium,
          color: AppConstants.darkTextPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        bodyLarge: _textStyle(
          baseTextTheme.bodyLarge,
          color: AppConstants.darkTextPrimary,
          fontSize: 14,
        ),
        bodyMedium: _textStyle(
          baseTextTheme.bodyMedium,
          color: AppConstants.darkTextSecondary,
          fontSize: 13,
        ),
        labelLarge: _textStyle(
          baseTextTheme.labelLarge,
          color: AppConstants.darkTextPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppConstants.darkBgSecondary,
        foregroundColor: AppConstants.darkTextPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: AppConstants.darkBgMain,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        iconTheme: const IconThemeData(color: AppConstants.darkTextPrimary),
        titleTextStyle: TextStyle(
          color: AppConstants.darkTextPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          fontFamily: GoogleFonts.inter().fontFamily,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppConstants.darkCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppConstants.darkBorder, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppConstants.darkCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppConstants.darkBorder, width: 1),
        ),
        titleTextStyle: TextStyle(
          color: AppConstants.darkTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: GoogleFonts.inter().fontFamily,
        ),
        contentTextStyle: TextStyle(
          color: AppConstants.darkTextSecondary,
          fontSize: 14,
          fontFamily: GoogleFonts.inter().fontFamily,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppConstants.darkCard,
        modalBackgroundColor: AppConstants.darkCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppConstants.darkElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppConstants.darkBorder, width: 1),
        ),
        textStyle: const TextStyle(color: AppConstants.darkTextPrimary, fontSize: 14),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: const TextStyle(color: AppConstants.darkTextPrimary, fontSize: 14),
        menuStyle: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(AppConstants.darkElevated),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppConstants.darkBorder, width: 1),
            ),
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppConstants.darkBgSecondary,
        selectedItemColor: AppConstants.darkAccentBlue,
        unselectedItemColor: AppConstants.darkTextSecondary,
        elevation: 0,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppConstants.darkBgSecondary,
        surfaceTintColor: Colors.transparent,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppConstants.darkTextSecondary,
        textColor: AppConstants.darkTextPrimary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return AppConstants.darkTextSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppConstants.darkAccentBlue;
          return AppConstants.darkElevated;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppConstants.darkAccentBlue;
          return AppConstants.darkBorder;
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppConstants.darkElevated,
        selectedColor: AppConstants.darkAccentBlue.withValues(alpha: 0.22),
        side: const BorderSide(color: AppConstants.darkBorder),
        labelStyle: const TextStyle(color: AppConstants.darkTextPrimary, fontSize: 12),
        secondaryLabelStyle: const TextStyle(color: AppConstants.darkTextPrimary, fontSize: 12),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppConstants.darkElevated,
        contentTextStyle: const TextStyle(color: AppConstants.darkTextPrimary, fontSize: 13),
        actionTextColor: AppConstants.darkAccentBlue,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppConstants.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppConstants.darkBgSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppConstants.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppConstants.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppConstants.darkAccentBlue, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppConstants.darkError, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppConstants.darkError, width: 1.8),
        ),
        hintStyle: const TextStyle(color: AppConstants.darkTextSecondary, fontSize: 14),
        labelStyle: const TextStyle(color: AppConstants.darkTextSecondary, fontSize: 14),
        prefixIconColor: AppConstants.darkTextSecondary,
        suffixIconColor: AppConstants.darkTextSecondary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppConstants.royalBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: GoogleFonts.inter().fontFamily,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppConstants.darkTextPrimary,
          side: const BorderSide(color: AppConstants.darkBorder, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: GoogleFonts.inter().fontFamily,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppConstants.darkAccentBlue,
          textStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontFamily: GoogleFonts.inter().fontFamily,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppConstants.darkBorder,
        thickness: 1,
        space: 24,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppConstants.royalBlue,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
    );
  }
}
