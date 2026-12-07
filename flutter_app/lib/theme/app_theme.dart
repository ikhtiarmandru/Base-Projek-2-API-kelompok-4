import 'package:flutter/material.dart';

/// Warna aplikasi SkyPlan: biru langit, putih awan, awan gelap, dan oranye sunset yang lembut.
class AppColors {
  AppColors._();

  // Biru langit
  static const skyDeep = Color(0xFF1565C0);
  static const sky = Color(0xFF2D8FE8);
  static const skyBright = Color(0xFF4AA9F0);
  static const skyLight = Color(0xFFEAF6FD);
  static const skyTint = Color(0xFFDCEEFB);
  static const skyBorder = Color(0xFFD3E8F6);

  // Awan gelap
  static const dusk = Color(0xFF2B3A5A);
  static const cloudDark = Color(0xFF4B5B7C);

  // Matahari login (kuning)
  static const sunYellow = Color(0xFFFFCA3A);

  // Oranye sunset (dibuat lembut, tidak menyala)
  static const sunsetGold = Color(0xFFF2C38F);
  static const sunset = Color(0xFFE3925A);
  static const sunsetTop = Color(0xFFD08049);
  static const sunsetDeep = Color(0xFFB2622F);
  static const sunsetBadgeTop = Color(0xFFE9B07F);
  static const sunsetBadgeBottom = Color(0xFFB8672F);
  static const sunsetSoft = Color(0xFFF8E6D6);
  static const sunsetText = Color(0xFF8A4A22);

  // Teks
  static const ink = Color(0xFF22304A);
  static const inkSoft = Color(0xFF5B7390);

  // Gradien
  static const headerGradient = [
    Color(0xFF2B3A5A),
    Color(0xFF1F5FB5),
    Color(0xFF4AA9F0),
  ];
  static const headerStops = [0.0, 0.42, 1.0];

  /// Latar login: campuran awan gelap, biru langit, putih awan, dan senja.
  static const loginGradient = [
    Color(0xFF2B3A5A),
    Color(0xFF2F62B0),
    Color(0xFF5BAAEB),
    Color(0xFFEAF3FA),
    Color(0xFFF3D2B4),
    Color(0xFFDE9565),
  ];
  static const loginStops = [0.0, 0.26, 0.46, 0.64, 0.82, 1.0];
}

/// Gaya tampilan untuk level keselamatan cuaca (SAFE / WARNING / DANGER).
class SafetyStyle {
  final Color fg;
  final Color bg;
  final Color border;
  final IconData icon;
  final String label;
  const SafetyStyle(this.fg, this.bg, this.border, this.icon, this.label);

  static SafetyStyle of(String? level) {
    switch (level) {
      case 'DANGER':
        return const SafetyStyle(Color(0xFFA32D2D), Color(0xFFFBE3E3), Color(0xFFF0B4B4),
            Icons.error_outline_rounded, 'Bahaya');
      case 'WARNING':
        return const SafetyStyle(Color(0xFF8A5A00), Color(0xFFFBEFD2), Color(0xFFEBCB82),
            Icons.warning_amber_rounded, 'Waspada');
      case 'SAFE':
        return const SafetyStyle(Color(0xFF146C48), Color(0xFFE3F5EC), Color(0xFFA9DCC3),
            Icons.check_circle_outline_rounded, 'Aman');
      default:
        return const SafetyStyle(Color(0xFF5B7390), Color(0xFFEAF0F6), Color(0xFFD3DEE9),
            Icons.cloud_off_rounded, 'Tanpa data');
    }
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.skyDeep,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.skyDeep,
      onPrimary: Colors.white,
      secondary: AppColors.sunsetDeep,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.sunsetSoft,
      onSecondaryContainer: AppColors.sunsetText,
      surface: Colors.white,
      onSurface: AppColors.ink,
      error: const Color(0xFFA32D2D),
    );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.skyLight,
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.sunsetDeep,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.skyDeep),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.skyDeep),
    );
  }
}

/// Dekorasi input seragam: lembut, membulat, biru langit.
InputDecoration appInput(String label, {IconData? icon, Widget? suffix}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: AppColors.inkSoft),
    prefixIcon: icon == null ? null : Icon(icon, color: AppColors.skyDeep),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.skyLight,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: border(AppColors.skyBorder),
    enabledBorder: border(AppColors.skyBorder),
    focusedBorder: border(AppColors.skyDeep, 1.6),
    errorBorder: border(const Color(0xFFA32D2D)),
    focusedErrorBorder: border(const Color(0xFFA32D2D), 1.6),
  );
}

/// Bayangan kartu: biru lembut.
BoxDecoration cardDecoration([double radius = 24]) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: AppColors.skyDeep.withAlpha(30),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
    );