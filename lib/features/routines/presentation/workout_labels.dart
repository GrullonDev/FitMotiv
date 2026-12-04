import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Display helpers for catalog values. The API returns English category and
/// difficulty names; known ones are translated, unknown ones shown as-is.
String _key(String value) =>
    value.trim().toLowerCase().replaceAll(RegExp('[-_]'), ' ');

String difficultyLabel(AppLocalizations l10n, String difficulty) =>
    switch (_key(difficulty)) {
      'beginner' => l10n.difficultyBeginner,
      'intermediate' => l10n.difficultyIntermediate,
      'advanced' => l10n.difficultyAdvanced,
      _ => difficulty,
    };

String categoryLabel(AppLocalizations l10n, String category) =>
    switch (_key(category)) {
      'cardio' => l10n.categoryCardio,
      'strength' => l10n.categoryStrength,
      'flexibility' => l10n.categoryFlexibility,
      'full body' => l10n.categoryFullBody,
      'core' => l10n.categoryCore,
      _ => category,
    };

IconData categoryIcon(String category) => switch (_key(category)) {
  'cardio' => Icons.directions_run,
  'strength' => Icons.fitness_center,
  'flexibility' => Icons.self_improvement,
  'full body' => Icons.sports_gymnastics,
  'core' => Icons.accessibility_new,
  _ => Icons.bolt,
};

/// 1 = beginner, 2 = intermediate, 3 = advanced, 0 = unknown.
int difficultyLevel(String difficulty) => switch (_key(difficulty)) {
  'beginner' => 1,
  'intermediate' => 2,
  'advanced' => 3,
  _ => 0,
};

/// Equipment names without the catalog's "None" placeholder.
List<String> realEquipment(List<String> equipment) => [
  for (final item in equipment)
    if (item.trim().isNotEmpty && _key(item) != 'none') item.trim(),
];

/// Lower-case, accent-free form for search matching ("Fuerza" ~ "fuérza").
String foldForSearch(String value) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const to = 'aaaaaeeeeiiiiooooouuuunc';
  final lower = value.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final i = from.indexOf(ch);
    out.write(i < 0 ? ch : to[i]);
  }
  return out.toString();
}
