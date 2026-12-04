import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Material 3 light/dark themes built from the Stitch design tokens
/// ([AppColors], [AppTypography], [AppRadii], [AppSpacing]).
///
/// All text uses the bundled Montserrat family: 400 for body text, 600 for
/// labels and buttons, 700 for headings and 800 for display text and key
/// metrics. Sizes follow the Stitch type scale; the user's text scaling is
/// applied on top by Flutter.
abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.lightScheme);

  static ThemeData dark() => _build(AppColors.darkScheme);

  static TextTheme _textTheme(TextTheme base, ColorScheme scheme) {
    return base
        .copyWith(
          displayLarge: base.displayLarge?.copyWith(
            fontWeight: AppTypography.display,
          ),
          displayMedium: base.displayMedium?.copyWith(
            fontWeight: AppTypography.display,
          ),
          displaySmall: base.displaySmall?.copyWith(
            fontSize: 30,
            height: 36 / 30,
            fontWeight: AppTypography.display,
            letterSpacing: -0.5,
          ),
          headlineLarge: base.headlineLarge?.copyWith(
            fontWeight: AppTypography.heading,
          ),
          headlineMedium: base.headlineMedium?.copyWith(
            fontSize: 24,
            height: 30 / 24,
            fontWeight: AppTypography.heading,
            letterSpacing: -0.25,
          ),
          headlineSmall: base.headlineSmall?.copyWith(
            fontSize: 20,
            height: 26 / 20,
            fontWeight: AppTypography.heading,
          ),
          titleLarge: base.titleLarge?.copyWith(
            fontSize: 18,
            height: 24 / 18,
            fontWeight: AppTypography.heading,
          ),
          titleMedium: base.titleMedium?.copyWith(
            fontSize: 16,
            height: 22 / 16,
            fontWeight: AppTypography.heading,
          ),
          titleSmall: base.titleSmall?.copyWith(
            fontWeight: AppTypography.heading,
          ),
          bodyLarge: base.bodyLarge?.copyWith(
            fontSize: 16,
            height: 24 / 16,
            fontWeight: AppTypography.body,
          ),
          bodyMedium: base.bodyMedium?.copyWith(
            fontSize: 14,
            height: 20 / 14,
            fontWeight: AppTypography.body,
          ),
          bodySmall: base.bodySmall?.copyWith(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: AppTypography.body,
          ),
          labelLarge: base.labelLarge?.copyWith(
            fontSize: 14,
            fontWeight: AppTypography.label,
          ),
          labelMedium: base.labelMedium?.copyWith(
            fontSize: 12,
            fontWeight: AppTypography.label,
          ),
          labelSmall: base.labelSmall?.copyWith(
            fontSize: 11,
            fontWeight: AppTypography.label,
            letterSpacing: 0.4,
          ),
        )
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
  }

  static ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppTypography.fontFamily,
    );
    final text = _textTheme(base.textTheme, scheme);
    // Buttons and tabs use the label weight at the 16 px title size.
    final buttonText = text.titleMedium?.copyWith(
      fontWeight: AppTypography.label,
    );
    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.headlineSmall,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.card),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: AppRadii.field,
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.field,
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.field,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(kMinTouchTarget, kMinTouchTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(kMinTouchTarget, kMinTouchTarget),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: AppRadii.pill,
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.primary,
        // Resolved per state: RawChip (FilterChip/InputChip) ignores
        // secondaryLabelStyle, so the selected colour must come from here.
        labelStyle: text.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? scheme.onSurface.withValues(alpha: 0.38)
                : states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurface,
          ),
        ),
        secondaryLabelStyle: text.labelLarge?.copyWith(color: scheme.onPrimary),
        checkmarkColor: scheme.onPrimary,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: AppRadii.pill,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorColor: scheme.primary,
        labelStyle: buttonText,
        unselectedLabelStyle: buttonText,
        dividerColor: scheme.outlineVariant,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHigh,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
