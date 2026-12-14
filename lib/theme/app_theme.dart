import 'package:flutter/material.dart';

/// Palette « Ciel » : bleu ciel dominant, soleil jaune en accent,
/// corail pour « perdu » et menthe pour « trouvé ».
class AppColors {
  static const sky = Color(0xFF38BDF8);
  static const skyLight = Color(0xFFBAE6FD);
  static const skyPale = Color(0xFFE0F2FE);
  static const skyDeep = Color(0xFF0369A1); // boutons : texte blanc lisible
  static const background = Color(0xFFF0F9FF);
  static const ink = Color(0xFF0B2A43); // texte foncé sur ciel clair
  static const sun = Color(0xFFFFC93C); // accent créatif
  static const lost = Color(0xFFF97066);
  static const lostDark = Color(0xFFB42318);
  static const found = Color(0xFF12B886);
  static const foundDark = Color(0xFF067647);

  /// Dégradé du ciel : aube claire en haut, bleu ciel franc en bas.
  static const gradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE0F2FE), skyLight, Color(0xFF5CC8FA)],
  );

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: skyDeep.withAlpha(32),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.sky).copyWith(
      primary: AppColors.skyDeep,
      secondary: AppColors.sun,
      surface: AppColors.background,
    );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: ThemeData.light().textTheme.apply(
            bodyColor: AppColors.ink,
            displayColor: AppColors.ink,
          ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        prefixIconColor: AppColors.skyDeep,
        floatingLabelStyle: const TextStyle(
          color: AppColors.skyDeep,
          fontWeight: FontWeight.w700,
        ),
        enabledBorder: border(AppColors.skyPale, 1.5),
        focusedBorder: border(AppColors.sky, 2.2),
        errorBorder: border(AppColors.lost),
        focusedErrorBorder: border(AppColors.lost, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.skyDeep,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(58),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.skyDeep,
          minimumSize: const Size.fromHeight(58),
          side: const BorderSide(color: AppColors.sky, width: 2),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.skyDeep,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}
