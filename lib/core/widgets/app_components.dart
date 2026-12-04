import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Rounded surface used for every content block (Stitch "card").
///
/// When [onTap] is set the whole card is one button for screen readers.
/// [semanticLabel], if given, replaces the content for screen readers.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md - AppSpacing.xs),
    this.color,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Padding(padding: padding, child: child);
    return Material(
      color: color ?? scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.card,
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              label: semanticLabel,
              excludeSemantics: semanticLabel != null,
              // Only needed when the subtree (and its InkWell) is excluded.
              onTap: semanticLabel != null ? onTap : null,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}

/// Compact screen title with an optional muted line above it (replaces app
/// bars on the top-level tabs) and an optional [trailing] widget, usually a
/// [InitialsAvatar].
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              Semantics(
                header: true,
                child: Text(title, style: theme.textTheme.headlineMedium),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}

/// Small coral circle with the user's initials. With [onTap] it is a button
/// named [semanticLabel] (48 dp touch target); without it, decorative.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.initials,
    this.onTap,
    this.semanticLabel,
    this.size = 40,
  }) : assert(
         onTap == null || semanticLabel != null,
         'A tappable avatar needs a semanticLabel.',
       );

  final String initials;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        // Fixed size: the circle does not grow with the text scale.
        textScaler: TextScaler.noScaling,
        style: theme.textTheme.titleSmall?.copyWith(
          fontSize: size * 0.38,
          color: theme.colorScheme.onPrimary,
        ),
      ),
    );
    if (onTap == null) return ExcludeSemantics(child: circle);
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: kMinTouchTarget / 2,
        child: SizedBox.square(
          dimension: size < kMinTouchTarget ? kMinTouchTarget : size,
          child: Center(child: circle),
        ),
      ),
    );
  }
}

/// Decorative soft glow painted behind the top of [child] (a radial
/// gradient in [color]). Ignored by screen readers and touches.
class TopGlow extends StatelessWidget {
  const TopGlow({
    super.key,
    required this.color,
    required this.child,
    this.height = 280,
    this.center = Alignment.topCenter,
  });

  final Color color;
  final Widget child;
  final double height;
  final Alignment center;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: height,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: center,
                    radius: 0.9,
                    colors: [
                      color.withValues(alpha: dark ? 0.22 : 0.14),
                      color.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Section title with an optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Circular tinted icon used as a leading visual in cards and tiles.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
    this.size = 40,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, size: size * 0.55, color: foreground),
      ),
    );
  }
}

/// Compact metric: icon, value and label. Text wraps when the system font
/// size is large, so give it unconstrained height (see [StatGrid]).
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.tone = StatTone.primary,
  });

  final IconData icon;
  final String value;
  final String label;
  final StatTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg) = tone.colors(theme.colorScheme);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md - AppSpacing.xs),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: AppRadii.tile,
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(icon: icon, background: bg, foreground: fg, size: 28),
            const SizedBox(height: AppSpacing.sm),
            Text(value, style: theme.textTheme.titleMedium?.tabular),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum StatTone {
  primary,
  secondary,
  tertiary;

  (Color, Color) colors(ColorScheme s) => switch (this) {
    StatTone.primary => (s.primaryContainer, s.onPrimaryContainer),
    StatTone.secondary => (s.secondaryContainer, s.onSecondaryContainer),
    StatTone.tertiary => (s.tertiaryContainer, s.onTertiaryContainer),
  };
}

/// Small non-interactive metadata pill (duration, difficulty, category).
class InfoPill extends StatelessWidget {
  const InfoPill({
    super.key,
    required this.label,
    this.icon,
    this.background,
    this.foreground,
  });

  final String label;
  final IconData? icon;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = foreground ?? theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: ShapeDecoration(
        color: background ?? theme.colorScheme.surfaceContainerLow,
        shape: AppRadii.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lays out [children] (usually [StatTile]s) in equal-width columns, as many
/// as fit at the current text scale, with rows sized to their tallest tile.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.children, this.minTileWidth = 104});

  final List<Widget> children;

  /// Minimum tile width at 100% text size; scaled with the text scaler.
  final double minTileWidth;

  @override
  Widget build(BuildContext context) {
    const gap = AppSpacing.sm;
    if (children.isEmpty) return const SizedBox.shrink();
    final minWidth = MediaQuery.textScalerOf(context).scale(minTileWidth);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (!width.isFinite) {
          // No width to share (e.g. horizontal scroll): stack at natural size.
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: gap),
                children[i],
              ],
            ],
          );
        }
        final fit = ((width + gap) / (minWidth + gap)).floor();
        final columns = fit.clamp(1, children.length);
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += columns) {
          final row = children.sublist(
            i,
            (i + columns).clamp(0, children.length),
          );
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < columns; j++) ...[
                    if (j > 0) const SizedBox(width: gap),
                    Expanded(
                      child: j < row.length ? row[j] : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: gap),
              rows[i],
            ],
          ],
        );
      },
    );
  }
}

/// Dialog for short forms (title, fields, primary and secondary buttons).
///
/// Unlike [AlertDialog], whose actions stay pinned below the content, the
/// title, fields and buttons share one scroll view. With large text and the
/// keyboard open (little height left) every field and the primary button can
/// still be scrolled into reach, without limiting the user's text scaling.
/// Buttons are full width and stacked, so long labels and large text fit.
class FormDialog extends StatelessWidget {
  const FormDialog({
    super.key,
    required this.title,
    required this.body,
    required this.primaryAction,
    required this.secondaryAction,
  });

  final String title;
  final Widget body;

  /// Usually a [FilledButton] (e.g. Save).
  final Widget primaryAction;

  /// Usually a [TextButton] (e.g. Cancel).
  final Widget secondaryAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final narrow = MediaQuery.sizeOf(context).width < 400;
    return Dialog(
      // Dialog already moves out of the keyboard (MediaQuery.viewInsets).
      insetPadding: EdgeInsets.symmetric(
        horizontal: narrow ? AppSpacing.md : 40,
        vertical: AppSpacing.lg,
      ),
      // Like AlertDialog: the route is named by the title's own node, so
      // screen readers announce the title once, as a heading.
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  header: true,
                  namesRoute: true,
                  child: Text(title, style: theme.textTheme.headlineSmall),
                ),
                const SizedBox(height: AppSpacing.md),
                body,
                const SizedBox(height: AppSpacing.lg),
                primaryAction,
                const SizedBox(height: AppSpacing.sm),
                secondaryAction,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
