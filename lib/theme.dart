import 'package:flutter/material.dart';

/// Paw Rescue design tokens — warm storybook pixel-art theme:
/// soft cream paper, crisp dark-outlined white cards, sunny rescue yellow
/// primary actions, warm coral-rose for urgent/new cases, mint for rescued.
abstract final class AppColors {
  static const Color paper = Color(0xFFFCFBF4);
  static const Color card = Colors.white;
  static const Color ink = Color(0xFF1F1A24);
  static const Color inkSoft = Color(0xFF7B746B);
  static const Color line = Color(0xFFE5DFD1);
  static const Color fieldBorder = Color(0xFFDAD3C6);

  static const Color primary = Color(0xFFFFC928);
  static const Color primaryDark = Color(0xFFF2B705);
  static const Color primarySoft = Color(0xFFFFF4CC);

  static const Color rescue = Color(0xFFE55B6E);
  static const Color rescueDark = Color(0xFFC0394E);
  static const Color rescueSoft = Color(0xFFFFE8EC);

  static const Color success = Color(0xFF3FA87B);
  static const Color successSoft = Color(0xFFE2F6EC);

  static const Color amber = Color(0xFFF2993A);
  static const Color amberSoft = Color(0xFFFFF0DD);

  // Case status colors
  static Color status(String s) => switch (s) {
    'New' => rescue,
    'Rescue in Progress' => amber,
    'Rescued' => success,
    _ => inkSoft,
  };

  static Color statusSoft(String s) => switch (s) {
    'New' => rescueSoft,
    'Rescue in Progress' => amberSoft,
    'Rescued' => successSoft,
    _ => line,
  };

  // Sunny gradient for avatars & decorative headers.
  static const LinearGradient pastelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFDF73), Color(0xFFFFC928)],
  );
}

abstract final class AppRadius {
  static const double card = 20;
  static const double field = 18;
  static const double pill = 999;
  static const double thumb = 56;
}

abstract final class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

/// Animal emoji + labels — map markers and chips distinguish animal types.
const Map<String, (String emoji, String label)> animalTypes = {
  'Cat': ('🐈', 'Cat'),
  'Dog': ('🐕', 'Dog'),
  'Rabbit': ('🐇', 'Rabbit'),
  'Ferret': ('🦫', 'Ferret'),
  'Hamster': ('🐹', 'Hamster'),
  'Other': ('🐾', 'Other'),
};

const Map<String, (String emoji, String label)> caseCategories = {
  'Injured': ('🩹', 'Injured'),
  'Abandoned': ('🏠', 'Abandoned'),
  'Trapped': ('🪤', 'Trapped'),
  'Lost Pet': ('🔍', 'Lost Pet'),
  'Suspected Cruelty': ('⚠️', 'Suspected Cruelty'),
};

const List<String> caseStatuses = ['New', 'Rescue in Progress', 'Rescued'];

class PawRescueTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: AppColors.ink,
        secondary: AppColors.rescue,
        onSecondary: Colors.white,
        surface: AppColors.card,
        onSurface: AppColors.ink,
        error: AppColors.rescue,
      ),
      scaffoldBackgroundColor: AppColors.paper,
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
          side: BorderSide(color: AppColors.ink, width: 1.4),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: const BorderSide(color: AppColors.fieldBorder, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: const BorderSide(color: AppColors.fieldBorder, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: const BorderSide(color: AppColors.ink, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: const BorderSide(color: AppColors.rescue, width: 1.6),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: const BorderSide(color: AppColors.rescue, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.ink,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(
            side: BorderSide(color: AppColors.ink, width: 1.8),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.card,
          foregroundColor: AppColors.ink,
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: AppColors.ink, width: 1.6),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        selectedColor: AppColors.primary,
        showCheckmark: false,
        shape: const StadiumBorder(),
        side: WidgetStateBorderSide.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return BorderSide(
            color: selected ? AppColors.ink : AppColors.fieldBorder,
            width: selected ? 1.6 : 1.3,
          );
        }),
        labelStyle: const TextStyle(
          color: AppColors.ink,
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primary,
        indicatorShape: const StadiumBorder(
          side: BorderSide(color: AppColors.ink, width: 1.4),
        ),
        labelTextStyle: WidgetStatePropertyAll(
          const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.ink,
        linearTrackColor: AppColors.primarySoft,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
        contentTextStyle: const TextStyle(
          color: AppColors.inkSoft,
          fontSize: 14,
          height: 1.45,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.ink, width: 1.6),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        menuPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.ink, width: 1.8),
        ),
        textStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: AppColors.primary,
        headerForegroundColor: AppColors.ink,
        rangePickerBackgroundColor: AppColors.paper,
        rangePickerSurfaceTintColor: Colors.transparent,
        rangePickerHeaderBackgroundColor: AppColors.primary,
        rangePickerHeaderForegroundColor: AppColors.ink,
        rangeSelectionBackgroundColor: AppColors.primarySoft,
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return null;
        }),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.ink;
          }
          return null;
        }),
        todayBackgroundColor: const WidgetStatePropertyAll(
          AppColors.primarySoft,
        ),
        todayForegroundColor: const WidgetStatePropertyAll(AppColors.ink),
        todayBorder: const BorderSide(color: AppColors.ink, width: 1.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.ink, width: 1.8),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          color: AppColors.paper,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
        actionTextColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: const TextStyle(
          color: AppColors.paper,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1.2,
        space: 16,
      ),
    );
  }
}
