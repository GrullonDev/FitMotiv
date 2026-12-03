import 'package:material_ui/material_ui.dart';

/// Design tokens from the FitMotiv Stitch design (light and dark palettes,
/// typography, spacing, radii and motion). Screens use these through [Theme]
/// and the shared widgets in `lib/core/widgets/`, not as raw values.
abstract final class AppColors {
  static const lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFAD2A0C),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFFDAD2),
    onPrimaryContainer: Color(0xFF4A0900),
    secondary: Color(0xFF006A2C),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFF7FFC97),
    onSecondaryContainer: Color(0xFF005F27),
    tertiary: Color(0xFF815100),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFEEDE),
    onTertiaryContainer: Color(0xFF4A2C00),
    error: Color(0xFFB41340),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDADF),
    onErrorContainer: Color(0xFF510017),
    surface: Color(0xFFE5F8EB),
    onSurface: Color(0xFF212F42),
    onSurfaceVariant: Color(0xFF4E5C71),
    surfaceBright: Color(0xFFF0FDF4),
    surfaceDim: Color(0xFFC8EED4),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEAF1FF),
    surfaceContainer: Color(0xFFDCE9FF),
    surfaceContainerHigh: Color(0xFFD3E4FF),
    surfaceContainerHighest: Color(0xFFC9DEFF),
    outline: Color(0xFF6A788D),
    outlineVariant: Color(0xFFA0AEC5),
    inverseSurface: Color(0xFF010F20),
    onInverseSurface: Color(0xFFD8E6FF),
    inversePrimary: Color(0xFFFF8F76),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );

  static const darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFF8F76),
    onPrimary: Color(0xFF5F0E00),
    primaryContainer: Color(0xFF7A1A04),
    onPrimaryContainer: Color(0xFFFFDAD2),
    secondary: Color(0xFF7FFC97),
    onSecondary: Color(0xFF00391A),
    secondaryContainer: Color(0xFF006E2D),
    onSecondaryContainer: Color(0xFFE4FFE2),
    tertiary: Color(0xFFFFB148),
    onTertiary: Color(0xFF573500),
    tertiaryContainer: Color(0xFF5E3B00),
    onTertiaryContainer: Color(0xFFFFDDB8),
    error: Color(0xFFFF6E84),
    onError: Color(0xFF490013),
    errorContainer: Color(0xFFA70138),
    onErrorContainer: Color(0xFFFFDADF),
    surface: Color(0xFF010F20),
    onSurface: Color(0xFFD8E6FF),
    onSurfaceVariant: Color(0xFF9EACC3),
    surfaceBright: Color(0xFF162D48),
    surfaceDim: Color(0xFF010F20),
    surfaceContainerLowest: Color(0xFF031427),
    surfaceContainerLow: Color(0xFF071A2F),
    surfaceContainer: Color(0xFF0C2037),
    surfaceContainerHigh: Color(0xFF112740),
    surfaceContainerHighest: Color(0xFF162D48),
    outline: Color(0xFF68768C),
    outlineVariant: Color(0xFF3B495C),
    inverseSurface: Color(0xFFF8F9FF),
    onInverseSurface: Color(0xFF48566A),
    inversePrimary: Color(0xFFB22D10),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );
}

/// Typography: Montserrat (bundled, see pubspec.yaml) is the only family.
abstract final class AppTypography {
  static const fontFamily = 'Montserrat';

  /// Body text.
  static const body = FontWeight.w400;

  /// Labels, chips, tabs and buttons.
  static const label = FontWeight.w600;

  /// Headings and titles.
  static const heading = FontWeight.w700;

  /// Large display text and key metrics.
  static const display = FontWeight.w800;
}

extension TabularFigures on TextStyle {
  /// Same-width digits, so timers and counters that change in place do not
  /// shift sideways (Montserrat's default digits are proportional).
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

/// 4-point spacing scale; [page] is the horizontal screen margin.
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const page = 20.0;
}

abstract final class AppRadii {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;

  static final card = BorderRadius.circular(xl);
  static final tile = BorderRadius.circular(lg);
  static final field = BorderRadius.circular(lg);
  static const pill = StadiumBorder();
}

abstract final class AppMotion {
  static const stateChange = Duration(milliseconds: 120);
  static const surfaceEnter = Duration(milliseconds: 280);
  static const curve = Curves.easeOut;
}

/// Minimum interactive size (Material and Apple HIG guidance).
const kMinTouchTarget = 48.0;
