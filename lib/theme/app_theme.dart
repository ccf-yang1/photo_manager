import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color bg = Color(0xFF0A0C10);
  static const Color bgSoft = Color(0xFF0F1218);
  static const Color surface = Color(0xFF14171D);
  static const Color surfaceHi = Color(0xFF1C2028);
  static const Color stroke = Color(0x1AFFFFFF);
  static const Color textPrimary = Color(0xFFF5F7FA);
  static const Color textSecondary = Color(0xFF8A93A6);
  static const Color textMuted = Color(0xFF5B6472);
  static const Color keep = Color(0xFF3DDC97);
  static const Color trash = Color(0xFFFF5A5F);
  static const Color accent = Color(0xFF7C9CFF);
  static const Color accentWarm = Color(0xFFFFC46B);
}

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    const ColorScheme scheme = ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.keep,
      surface: AppColors.surface,
      error: AppColors.trash,
      onPrimary: Color(0xFF07090D),
      onSurface: AppColors.textPrimary,
    );

    final ThemeData base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bg,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      splashFactory: InkRipple.splashFactory,
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceHi,
        contentTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        insetPadding: EdgeInsets.fromLTRB(20, 0, 20, 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
