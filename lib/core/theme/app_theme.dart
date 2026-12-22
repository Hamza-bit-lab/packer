import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Packer design tokens (light mode only), shared with the web app.
///
/// "Lagoon" palette:
/// * Mint — highlight: icon chips, active dots, accents on dark surfaces.
/// * Deep ink-green — all text, plus the one dark hero card per screen.
/// * Teal — the action color: primary buttons, links, focus, toggles.
/// * Cool greys — page background and quiet surfaces. Cards are white and
///   borderless, lifted by a very soft shadow.
///
/// Never put white text on mint, or mint text on white.
class AppColors {
  AppColors._();

  // Brand highlight.
  static const Color primary = Color(0xFF6EE7B7); // Mint
  static const Color primaryDark = Color(0xFF4FD3A0);
  static const Color primarySoft = Color(0xFFDDF7EC);

  /// Text/icon color on [primary] surfaces.
  static const Color onPrimary = Color(0xFF0D2321);

  // Action color.
  static const Color accent = Color(0xFF0B6B57); // Deep Teal
  static const Color accentDark = Color(0xFF085443);
  static const Color accentSoft = Color(0xFFDFF3EC);
  static const Color onAccent = Color(0xFFFFFFFF);

  // Espresso ink — text and dark surfaces.
  static const Color ink = Color(0xFF0D2321);
  static const Color inkSoft = Color(0xFF1B3B37);
  static const Color onInk = Color(0xFFFFFFFF);
  static const Color onInkMuted = Color(0xB3FFFFFF);
  static const Color textPrimary = ink;
  static const Color textSecondary = Color(0xFF51635F); // 6:1 on white
  static const Color textTertiary = Color(0xFF5F706C); // hints, 5:1 on white

  // Surfaces.
  static const Color background = Color(0xFFF0F4F2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF4F7F5);
  static const Color field = Color(0xFFEDF1EF);
  static const Color border = Color(0xFFE1E8E5);
  static const Color divider = Color(0xFFEAF0ED);

  // Status.
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFE7F6EC);
  static const Color warning = Color(0xFFB36A00);
  static const Color warningSoft = Color(0xFFFFF4DB);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color info = accent;
  static const Color infoSoft = accentSoft;
  static const Color secondary = warning;

  /// Rating stars.
  static const Color star = ink;

  // Neutral info chips; color is reserved for status.
  static const Color lavenderTint = surfaceMuted;
  static const Color onLavenderTint = textSecondary;
  static const Color mintTint = surfaceMuted;
  static const Color onMintTint = textSecondary;
  static const Color peachTint = surfaceMuted;
  static const Color onPeachTint = textSecondary;
  static const Color skyTint = surfaceMuted;
  static const Color onSkyTint = textSecondary;

  /// Returns [fg], darkened only as far as needed to reach [minRatio]
  /// contrast against [bg]. Use for colored text on tinted backgrounds.
  static Color legibleOn(Color fg, Color bg, {double minRatio = 4.6}) {
    final hsl = HSLColor.fromColor(fg);
    var lightness = hsl.lightness;
    var color = fg;
    while (_contrast(color, bg) < minRatio && lightness > 0.05) {
      lightness -= 0.02;
      color = hsl.withLightness(lightness).toColor();
    }
    return color;
  }

  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, primary],
  );
}

/// Shared corner-radius values.
class AppRadii {
  AppRadii._();

  static const double sheet = 28;
  static const double card = 24;
  static const double tile = 18;
  static const double field = 16;
  static const double button = 14;
  static const double pill = 999;
}

/// 4/8-based spacing scale.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Horizontal page padding used by every screen.
  static const double page = 20;
}

/// Very soft, warm shadows. Cards have no border; the shadow does the work.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0D0D2321), blurRadius: 24, offset: Offset(0, 10)),
    BoxShadow(color: Color(0x060D2321), blurRadius: 4, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> subtle = [
    BoxShadow(color: Color(0x0A0D2321), blurRadius: 12, offset: Offset(0, 4)),
  ];

  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x1F0D2321), blurRadius: 30, offset: Offset(0, 12)),
  ];
}

/// Ready-made decorations shared across screens.
class AppDecorations {
  AppDecorations._();

  /// White, borderless card on the grey page.
  static BoxDecoration card({double radius = AppRadii.card, Color? color}) {
    return BoxDecoration(
      color: color ?? AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: AppShadows.card,
    );
  }

  /// Quiet grey well inside a white card.
  static BoxDecoration flatCard({double radius = AppRadii.tile, Color? color}) {
    return BoxDecoration(
      color: color ?? AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(radius),
    );
  }

  /// The one dark highlight card on a screen.
  static BoxDecoration inkCard({double radius = AppRadii.card}) {
    return BoxDecoration(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(radius),
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    const stadium = StadiumBorder();
    final fieldRadius = BorderRadius.circular(AppRadii.field);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      // Smooth iOS-style slide with edge-swipe back on every platform.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accent,
        brightness: Brightness.light,
        primary: AppColors.accent,
        onPrimary: AppColors.onAccent,
        secondary: AppColors.primary,
        onSecondary: AppColors.onPrimary,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.error,
      ),
      textTheme: TextTheme(
        // Big page titles ("My bookings", "Inbox").
        headlineLarge: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          height: 1.1,
          color: AppColors.textPrimary,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: AppColors.textPrimary,
        ),
        // Section titles within a page.
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: AppColors.textPrimary,
        ),
        // Card/tile titles.
        titleMedium: TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
          color: AppColors.textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
          color: AppColors.textSecondary,
          height: 1.4,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.textTertiary,
        ),
        labelLarge: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
          color: AppColors.textSecondary,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      iconTheme: IconThemeData(color: AppColors.textSecondary, size: 20),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: AppColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.textSecondary,
        titleTextStyle: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 13,
          color: AppColors.textSecondary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.tile),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.field,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: TextStyle(color: AppColors.textTertiary, fontSize: 14.5),
        labelStyle: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          color: AppColors.accent,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        border: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: AppColors.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: AppColors.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: AppColors.error, width: 1.5),
        ),
        errorStyle: TextStyle(
          color: AppColors.error,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          disabledBackgroundColor: AppColors.accent.withValues(alpha: 0.35),
          disabledForegroundColor: AppColors.onAccent.withValues(alpha: 0.85),
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          shape: stadium,
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: AppColors.onInk,
          minimumSize: const Size.fromHeight(54),
          shape: stadium,
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          backgroundColor: AppColors.surface,
          side: BorderSide(color: AppColors.border, width: 1.4),
          minimumSize: const Size.fromHeight(50),
          shape: stadium,
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          shape: stadium,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.ink,
        foregroundColor: AppColors.primary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: stadium,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.ink,
        disabledColor: AppColors.surfaceMuted,
        side: BorderSide(color: AppColors.border),
        shape: stadium,
        showCheckmark: false,
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.onInk,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.accent
              : AppColors.border,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.accent
              : Colors.transparent,
        ),
        side: BorderSide(color: AppColors.textTertiary, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.divider,
        circularTrackColor: Colors.transparent,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.textPrimary,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorColor: AppColors.accent,
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sheet),
        ),
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: AppColors.textPrimary,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
        ),
      ),
    );
  }
}
