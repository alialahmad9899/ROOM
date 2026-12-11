import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

/// Central semantic palette for the HULUL Ice / Modern Tech identity.
/// New UI should use the semantic names; legacy names below remain available
/// so existing screens can adopt the new identity without changing behavior.
abstract final class AppColors {
  // Brand and surfaces.
  static const primary = Color(0xFF4169D8);
  static const primaryStrong = Color(0xFF3159C7);
  static const accent = Color(0xFF365CC5);
  static const ice = Color(0xFFB9CCF5);
  static const background = Color(0xFFF7F9FD);
  static const card = Colors.white;
  static const surface = Color(0xFFF1F5FC);
  static const softBlue = Color(0xFFE8F0FC);

  // Text and borders.
  static const ink = Color(0xFF273653);
  static const muted = Color(0xFF66758E);
  static const line = Color(0xFFE4EAF4);

  // Functional states. These colors communicate status, not decoration.
  static const ok = Color(0xFF21845B);
  static const okSoft = Color(0xFFE5F5ED);
  static const okInk = Color(0xFF176640);
  static const warning = Color(0xFF9A641F);
  static const warningSoft = Color(0xFFFFF4E3);
  static const error = Color(0xFFC23B4A);
  static const errorSoft = Color(0xFFFDECEF);

  // Backward-compatible aliases used by existing screens.
  // They now resolve to the Ice palette; no screen needs a data-layer change.
  static const navy = primary;
  static const navyLight = accent;
  static const navySoft = softBlue;
  static const gold = primary;
  static const goldInk = ink;
  static const goldText = primary;
  static const goldLight = ice;
  static const goldSoft = softBlue;
}

/// Shared type scale. Keep text sizes consistent across client and admin.
abstract final class AppText {
  static const xs = 12.0;
  static const s = 13.5;
  static const m = 15.0;
  static const l = 17.0;
  static const xl = 20.0;
  static const xxl = 26.0;
}

/// Shared spacing scale.
abstract final class AppSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
}

/// Shared corner-radius scale.
abstract final class AppRadius {
  static const small = 10.0;
  static const button = 14.0;
  static const tile = 18.0;
  static const card = 22.0;
  static const pill = 999.0;
}

/// Use the phone's system font on native devices for reliable Arabic glyphs.
/// The web build keeps the bundled Plex Arabic font. PDF exports continue to
/// embed their dedicated font independently of the app UI.
const String? appFont = null;

/// A restrained cool shadow; outlines carry most of the component separation.
const appShadow = [
  BoxShadow(
    color: Color(0x0C273653),
    blurRadius: 16,
    offset: Offset(0, 5),
  ),
];

/// Brand gradients are reserved for high-priority actions and hero surfaces.
const navyGradient = LinearGradient(
  begin: AlignmentDirectional.topStart,
  end: AlignmentDirectional.bottomEnd,
  colors: [AppColors.accent, AppColors.primaryStrong],
);
const goldGradient = LinearGradient(
  begin: AlignmentDirectional.topStart,
  end: AlignmentDirectional.bottomEnd,
  colors: [AppColors.accent, AppColors.primary],
);

/// Short fade with a slight rise, shared by Android, iOS and desktop.
class _SoftPageTransition extends PageTransitionsBuilder {
  const _SoftPageTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.025), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.ice,
    onSecondary: AppColors.ink,
    surface: AppColors.card,
    onSurface: AppColors.ink,
    error: AppColors.error,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: kIsWeb ? 'PlexArabic' : appFont,
  );
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.button),
    borderSide: const BorderSide(color: AppColors.line),
  );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: _SoftPageTransition(),
      TargetPlatform.iOS: _SoftPageTransition(),
      TargetPlatform.windows: _SoftPageTransition(),
      TargetPlatform.linux: _SoftPageTransition(),
      TargetPlatform.macOS: _SoftPageTransition(),
    }),
    textTheme: base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: AppColors.line)),
      titleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: AppText.l,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFFBFCFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        textStyle: const TextStyle(
          fontFamily: appFont,
          fontSize: AppText.m,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.line),
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: AppColors.softBlue,
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.line),
      showCheckmark: false,
      labelStyle: TextStyle(
        fontFamily: appFont,
        fontWeight: FontWeight.w600,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primaryStrong
              : AppColors.ink,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(
        fontFamily: appFont,
        color: Colors.white,
        fontSize: AppText.m,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: AppColors.ice,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
      elevation: 4,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: AppText.l,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.line,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.tile)),
      titleTextStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: AppText.m,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      subtitleTextStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: AppText.s,
        color: AppColors.muted,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? Colors.white : AppColors.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.primary : AppColors.line,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.primary : Colors.transparent,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: const BorderSide(color: AppColors.muted, width: 1.5),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.primary : AppColors.muted,
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.softBlue,
      circularTrackColor: Colors.transparent,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.tile)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.softBlue : Colors.white,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primaryStrong
              : AppColors.ink,
        ),
        side: WidgetStateProperty.all(const BorderSide(color: AppColors.line)),
        textStyle: WidgetStateProperty.all(
          const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w600),
        ),
      ),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      iconColor: AppColors.primary,
      collapsedIconColor: AppColors.muted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.tile)),
      collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.tile)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.softBlue,
      elevation: 0,
      height: 72,
      shadowColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? AppColors.primary : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: appFont,
          fontSize: AppText.xs,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w400,
          color: states.contains(WidgetState.selected) ? AppColors.primary : AppColors.muted,
        ),
      ),
    ),
  );
}

/// Shared white surface with a fine border and a quiet cool shadow.
/// Keep this for grouped content; do not wrap every row in an AppCard.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
          boxShadow: appShadow,
        ),
        child: Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.card),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// Brand name widget. The second brand word follows the Ice palette accent.
class BrandTitle extends StatelessWidget {
  const BrandTitle({
    super.key,
    required this.a,
    required this.b,
    this.size = 22,
    this.color = Colors.white,
  });

  final String a;
  final String b;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: a,
              style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: color),
            ),
            const TextSpan(text: ' '),
            TextSpan(
              text: b,
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w800,
                color: color == Colors.white ? AppColors.ice : AppColors.primaryStrong,
              ),
            ),
          ],
        ),
      );
}
