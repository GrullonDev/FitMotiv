// Montserrat typography: theme weights, tabular figures, and numbers that
// change in place without shifting (full app stack with a fake server).
import 'package:fit_motiv/core/app/app_theme.dart';
import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_fonts.dart';
import '../helpers/fake_http.dart' show ok;
import 'full_stack_test.dart' show FakeServer;
import 'stitch_screens_test.dart' show boot, openTab;

double _width(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Width of the glyphs a [Text] actually paints (not its layout box, which
/// can be stretched by its parent).
double _paintedWidth(WidgetTester t, Finder text) {
  final paragraph = t.renderObject<RenderParagraph>(
    find.descendant(of: text, matching: find.byType(RichText)),
  );
  final length = paragraph.text.toPlainText().length;
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: length),
  );
  final left = boxes.map((b) => b.left).reduce((a, b) => a < b ? a : b);
  final right = boxes.map((b) => b.right).reduce((a, b) => a > b ? a : b);
  return right - left;
}

bool _isTabular(TextStyle? style) =>
    style?.fontFeatures?.contains(const FontFeature.tabularFigures()) ?? false;

void main() {
  setUpAll(loadAppFonts);

  test('theme uses Montserrat with 400 body, 600 labels, 700-800 headings', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final text = theme.textTheme;
      final roles = <String, (TextStyle?, FontWeight)>{
        'displayLarge': (text.displayLarge, FontWeight.w800),
        'displayMedium': (text.displayMedium, FontWeight.w800),
        'displaySmall': (text.displaySmall, FontWeight.w800),
        'headlineLarge': (text.headlineLarge, FontWeight.w700),
        'headlineMedium': (text.headlineMedium, FontWeight.w700),
        'headlineSmall': (text.headlineSmall, FontWeight.w700),
        'titleLarge': (text.titleLarge, FontWeight.w700),
        'titleMedium': (text.titleMedium, FontWeight.w700),
        'titleSmall': (text.titleSmall, FontWeight.w700),
        'bodyLarge': (text.bodyLarge, FontWeight.w400),
        'bodyMedium': (text.bodyMedium, FontWeight.w400),
        'bodySmall': (text.bodySmall, FontWeight.w400),
        'labelLarge': (text.labelLarge, FontWeight.w600),
        'labelMedium': (text.labelMedium, FontWeight.w600),
        'labelSmall': (text.labelSmall, FontWeight.w600),
      };
      for (final MapEntry(key: role, value: (style, weight)) in roles.entries) {
        expect(style?.fontFamily, 'Montserrat', reason: role);
        expect(style?.fontWeight, weight, reason: role);
      }
      final button = theme.filledButtonTheme.style!.textStyle!.resolve({})!;
      expect(button.fontFamily, 'Montserrat');
      expect(button.fontWeight, FontWeight.w600);
      expect(theme.tabBarTheme.labelStyle?.fontWeight, FontWeight.w600);
    }
  });

  test('tabular figures give every digit the same width', () {
    final theme = AppTheme.light().textTheme;
    for (final style in [
      theme.bodyMedium!,
      theme.labelLarge!,
      theme.titleLarge!,
      theme.displayMedium!,
    ]) {
      // Montserrat's default digits are proportional ('1' is narrow), which
      // also proves the real font is loaded.
      expect(_width('1', style), lessThan(_width('0', style)));

      final tabular = style.tabular;
      final widths = {for (var d = 0; d < 10; d++) _width('$d', tabular)};
      expect(widths, hasLength(1), reason: '${style.fontWeight}');
      expect(_width('1:11', tabular), _width('8:08', tabular));
      expect(_width('11.1', tabular), _width('80.0', tabular));
    }
  });

  testWidgets('workout timer keeps its width while counting down', (t) async {
    const exercise = {
      'id': 'e1',
      'name': 'Plank',
      'description': '',
      'category': 'Core',
      'seconds': 30,
      'reps': null,
      'rest_seconds': 0,
      'sort_order': 1,
      'image_url': '',
    };
    final workout = {
      'id': 'w-core',
      'name': 'Core Crusher',
      'description': 'Abs',
      'duration': 10,
      'difficulty': 'beginner',
      'category': 'core',
      'equipment': <String>[],
    };
    final s = FakeServer()..workouts = [workout];
    s.overrides['/workouts/w-core'] = (_) => ok({
      ...workout,
      'exercises': [exercise],
    });
    await boot(t, s);
    await openTab(t, 'Routines');
    await t.tap(find.text('Core Crusher'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('start_workout')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));

    final timer = find.byKey(const Key('player_timer'));
    expect(_isTabular(t.widget<Text>(timer).style), isTrue);
    final widths = <String, double>{};
    final centers = <double>{};
    // 30 down to 10: every two-digit value, including the narrow 1s.
    for (var i = 0; i <= 20; i++) {
      widths[t.widget<Text>(timer).data!] = _paintedWidth(t, timer);
      centers.add(t.getCenter(timer).dx);
      await t.pump(const Duration(seconds: 1));
    }
    expect(widths.keys, containsAll(['30', '21', '11', '10']));
    expect(widths.values.toSet(), hasLength(1), reason: '$widths');
    expect(centers, hasLength(1));

    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Quit'));
    await t.pumpAndSettle();
  });

  testWidgets('water count keeps its width when a glass is added', (t) async {
    final s = FakeServer();
    await boot(t, s);
    final count = find.byKey(const Key('water_count'));
    expect(_isTabular(t.widget<Text>(count).style), isTrue);
    final before = _paintedWidth(t, count);
    expect(t.widget<Text>(count).data, '0 of 8 glasses');
    await t.tap(find.byKey(const Key('water_add')));
    await t.pumpAndSettle();
    expect(t.widget<Text>(count).data, '1 of 8 glasses');
    expect(_paintedWidth(t, count), before);
    expect(s.glasses, 1);
  });
}
