import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

/// Brand tokens (same as the approved prototype). Every screen takes colours,
/// radii, shadows and spacing from here.
abstract final class AppColors {
  // Lighter look (owner 2026-12-02: "not so dark or heavy"): a calmer,
  // lighter blue instead of the deep navy; gold only for small accents.
  static const navy = Color(0xFF1F4E89);
  static const gold = Color(0xFFD4A537);
  static const background = Color(0xFFF7F8FA);
  static const card = Colors.white;
  static const ink = Color(0xFF1B2533);
  static const muted = Color(0xFF6B7686);
  static const ok = Color(0xFF1E9E62);
  static const error = Color(0xFFC23B3B);
  static const line = Color(0xFFE6EAF0);
  static const goldSoft = Color(0xFFFBF3DF);
  // Design system 2026-11-26: the only tints/inks screens may use.
  static const goldInk = Color(0xFF6B4E0E); // text on gold / gold-soft
  static const goldText = Color(0xFF8A6412); // gold-ish text on white
  static const goldLight = Color(0xFFE9B949); // highlights, gradient top
  static const navyLight = Color(0xFF3567A8); // gradient top, pressed navy
  static const navySoft = Color(0xFFEDF3FB); // light blue tint
  static const surface = Color(0xFFF1F3F6); // light grey boxes
  static const okSoft = Color(0xFFE2F5EC);
  static const okInk = Color(0xFF1E6B3E);
  static const errorSoft = Color(0xFFFDECEC);
}

/// Type scale (2026-11-26): the ONLY font sizes in the app.
abstract final class AppText {
  static const xs = 12.0; // small notes, badges
  static const s = 13.5; // secondary text, captions
  static const m = 15.0; // body, buttons
  static const l = 17.0; // titles of rows and cards, app bar
  static const xl = 20.0; // section / screen headings
  static const xxl = 26.0; // big numbers, hero heading
}

abstract final class AppSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
}

abstract final class AppRadius {
  // Design system 2026-11-26: subtle corners, three sizes + pill.
  static const small = 8.0;
  static const button = 12.0;
  static const tile = 14.0;
  static const card = 16.0;
  static const pill = 999.0;
}

/// Round 11 (owner 2026-12-02: "like the phone's font, clear and nice"):
/// null = the phone's own system font (Android: Roboto + Noto Arabic,
/// iPhone: San Francisco + SF Arabic). PDFs keep IBM Plex Sans Arabic
/// (assets/fonts), which they embed.
const String? appFont = null;

/// Soft two-layer navy shadow used by cards and tiles (a tight one for the
/// edge + a wide faint one for depth, 2026-11-24 polish).
const appShadow = [
  // Lighter look 2026-12-02: barely there; the thin line carries the card.
  BoxShadow(color: Color(0x081F4E89), blurRadius: 6, offset: Offset(0, 2)),
];

/// Brand gradients: navy for the office tiles and the home header, gold for
/// the one service nobody else offers.
const navyGradient = LinearGradient(
  begin: AlignmentDirectional.topStart,
  end: AlignmentDirectional.bottomEnd,
  colors: [AppColors.navyLight, AppColors.navy],
);
const goldGradient = LinearGradient(
  begin: AlignmentDirectional.topStart,
  end: AlignmentDirectional.bottomEnd,
  colors: [Color(0xFFE8C063), AppColors.gold],
);

/// Page change: short fade + small rise (calmer than the default zoom).
class _SoftPageTransition extends PageTransitionsBuilder {
  const _SoftPageTransition();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.035), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.navy,
    primary: AppColors.navy,
    onPrimary: Colors.white,
    secondary: AppColors.gold,
    onSecondary: AppColors.navy,
    surface: AppColors.card,
    onSurface: AppColors.ink,
    error: AppColors.error,
  );
  // The web has no phone font with Arabic letters: it keeps Plex there.
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: kIsWeb ? 'PlexArabic' : appFont);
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
    // Lighter look 2026-12-02: white top bars with a thin line, dark text.
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: AppColors.line)),
      titleTextStyle: TextStyle(
          fontFamily: appFont, fontSize: AppText.l, fontWeight: FontWeight.w700, color: AppColors.ink),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.navy, width: 1.6)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 50),
        textStyle: const TextStyle(fontFamily: appFont, fontSize: AppText.m, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.line),
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: AppColors.navy,
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.line),
      showCheckmark: false,
      // The state colour sits INSIDE a plain style: a state style is lost
      // when the chip merges it, and unselected labels came out white on
      // white (owner 2026-12-03).
      labelStyle: TextStyle(
          fontFamily: appFont,
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith(
              (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.navy)),
    ),
    // 2026-11-24 polish: one look for the shared pieces on every screen.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(
          fontFamily: appFont, color: Colors.white, fontSize: AppText.m, fontWeight: FontWeight.w600),
      actionTextColor: AppColors.gold,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
      elevation: 6,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: const TextStyle(
          fontFamily: appFont, fontSize: AppText.l, fontWeight: FontWeight.w700, color: AppColors.ink),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.line,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.navy,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.tile)),
      titleTextStyle: const TextStyle(
          fontFamily: appFont, fontSize: AppText.m, fontWeight: FontWeight.w600, color: AppColors.ink),
      subtitleTextStyle: const TextStyle(fontFamily: appFont, fontSize: AppText.s, color: AppColors.muted),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.muted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.ok : AppColors.line),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.navy : Colors.transparent),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: const BorderSide(color: AppColors.muted, width: 1.5),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.navy : AppColors.muted),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.navy,
      linearTrackColor: AppColors.navySoft,
      circularTrackColor: Colors.transparent,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.navy,
      foregroundColor: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.tile)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.navy : Colors.white),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.navy),
        side: WidgetStateProperty.all(const BorderSide(color: AppColors.line)),
        textStyle: WidgetStateProperty.all(
            const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w600)),
      ),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      iconColor: AppColors.navy,
      collapsedIconColor: AppColors.muted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.tile)),
      collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.tile)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.navy,
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      // Phase 4 (2026-11-26): calm navy tint on the active tab (gold stays
      // for the few real highlights), no shadow.
      indicatorColor: AppColors.navySoft,
      elevation: 0,
      height: 68,
      shadowColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? AppColors.navy : AppColors.muted)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontFamily: appFont,
          fontSize: AppText.xs,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w400,
          color: s.contains(WidgetState.selected) ? AppColors.navy : AppColors.muted)),
    ),
  );
}

/// White rounded box with the brand shadow. Uses a Material inside so
/// ListTiles and ink splashes paint correctly.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14)});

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

/// Top bar title: "حلول" in white + "ألمانيا" in gold, like the prototype.
class BrandTitle extends StatelessWidget {
  const BrandTitle(
      {super.key, required this.a, required this.b, this.size = 22, this.color = Colors.white});

  final String a;
  final String b;
  final double size;

  /// Colour of the first word (white on navy, navy on the light home).
  final Color color;

  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: [
        TextSpan(text: a, style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: color)),
        const TextSpan(text: ' '),
        TextSpan(
            text: b,
            style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: AppColors.gold)),
      ]));
}
