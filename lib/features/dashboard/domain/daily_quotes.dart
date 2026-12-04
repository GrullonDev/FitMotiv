/// One motivational quote with its reviewed translations. [id] is stable:
/// switching language shows the translation of the same quote.
class DailyQuote {
  const DailyQuote({required this.id, required this.en, required this.es});

  final String id;
  final String en;
  final String es;

  /// Text in [languageCode]; English when that translation is missing.
  String textFor(String languageCode) =>
      languageCode == 'es' && es.isNotEmpty ? es : en;
}

/// Bundled, curated quotes. Append new quotes at the end with a new id;
/// never reuse or reorder ids.
abstract final class DailyQuotes {
  static const catalog = <DailyQuote>[
    DailyQuote(
      id: 'q01',
      en: 'Every rep counts. Start with one.',
      es: 'Cada repetición cuenta. Empieza con una.',
    ),
    DailyQuote(
      id: 'q02',
      en: 'Showing up today is already a win.',
      es: 'Estar aquí hoy ya es una victoria.',
    ),
    DailyQuote(
      id: 'q03',
      en: 'Small steps every day add up to big changes.',
      es: 'Pequeños pasos cada día suman grandes cambios.',
    ),
    DailyQuote(
      id: 'q04',
      en: "You don't have to be fast. You just have to keep going.",
      es: 'No tienes que ir rápido. Solo tienes que seguir.',
    ),
    DailyQuote(
      id: 'q05',
      en: "Strength grows when you don't quit.",
      es: 'La fuerza crece cuando no te rindes.',
    ),
    DailyQuote(
      id: 'q06',
      en: 'Move a little today. Your future self will thank you.',
      es: 'Muévete un poco hoy. Tu yo del futuro te lo agradecerá.',
    ),
    DailyQuote(
      id: 'q07',
      en: 'Progress, not perfection.',
      es: 'Progreso, no perfección.',
    ),
    DailyQuote(
      id: 'q08',
      en: 'Ten minutes is better than zero.',
      es: 'Diez minutos son mejor que cero.',
    ),
    DailyQuote(
      id: 'q09',
      en: 'Rest is part of the plan, not a step back.',
      es: 'Descansar es parte del plan, no un paso atrás.',
    ),
    DailyQuote(
      id: 'q10',
      en: 'Consistency beats intensity.',
      es: 'La constancia le gana a la intensidad.',
    ),
    DailyQuote(
      id: 'q11',
      en: 'Breathe, focus and give it your best.',
      es: 'Respira, concéntrate y da lo mejor de ti.',
    ),
    DailyQuote(
      id: 'q12',
      en: "The hardest part is starting. You've got this.",
      es: 'Lo más difícil es empezar. Tú puedes.',
    ),
    DailyQuote(
      id: 'q13',
      en: 'Celebrate every step forward.',
      es: 'Celebra cada paso hacia adelante.',
    ),
    DailyQuote(
      id: 'q14',
      en: 'Hydrate, move and own your effort.',
      es: 'Hidrátate, muévete y reconoce tu esfuerzo.',
    ),
    DailyQuote(
      id: 'q15',
      en: "Today's effort is tomorrow's strength.",
      es: 'El esfuerzo de hoy es la fuerza de mañana.',
    ),
    DailyQuote(
      id: 'q16',
      en: 'You are stronger than your excuses.',
      es: 'Eres más fuerte que tus excusas.',
    ),
    DailyQuote(
      id: 'q17',
      en: 'One workout at a time.',
      es: 'Un entrenamiento a la vez.',
    ),
    DailyQuote(
      id: 'q18',
      en: 'Sweat now, smile later.',
      es: 'Suda ahora, sonríe después.',
    ),
    DailyQuote(
      id: 'q19',
      en: 'Listen to your body and keep moving.',
      es: 'Escucha a tu cuerpo y sigue en movimiento.',
    ),
    DailyQuote(
      id: 'q20',
      en: 'Discipline is choosing what you want most over what you want now.',
      es:
          'La disciplina es elegir lo que más quieres por encima de lo que '
          'quieres ahora.',
    ),
    DailyQuote(
      id: 'q21',
      en: 'Good form first. Speed comes later.',
      es: 'Primero la buena técnica. La velocidad llega después.',
    ),
    DailyQuote(
      id: 'q22',
      en: 'A short walk still counts.',
      es: 'Una caminata corta también cuenta.',
    ),
    DailyQuote(
      id: 'q23',
      en: 'Be patient. Results take time.',
      es: 'Ten paciencia. Los resultados llevan tiempo.',
    ),
    DailyQuote(
      id: 'q24',
      en: 'Finish strong, even if you started slow.',
      es: 'Termina con fuerza, aunque hayas empezado despacio.',
    ),
    DailyQuote(
      id: 'q25',
      en: 'Your only competition is who you were yesterday.',
      es: 'Tu única competencia es quien eras ayer.',
    ),
    DailyQuote(
      id: 'q26',
      en: 'Energy comes from moving, not from waiting.',
      es: 'La energía viene de moverte, no de esperar.',
    ),
    DailyQuote(id: 'q27', en: 'Make today count.', es: 'Haz que hoy cuente.'),
    DailyQuote(
      id: 'q28',
      en: 'Keep the promises you make to yourself.',
      es: 'Cumple las promesas que te haces.',
    ),
    DailyQuote(
      id: 'q29',
      en: 'Every drop of sweat is a step forward.',
      es: 'Cada gota de sudor es un paso adelante.',
    ),
    DailyQuote(
      id: 'q30',
      en: 'Be proud of how far you have come.',
      es: 'Valora todo lo que has avanzado.',
    ),
  ];

  /// Days since 2024-01-01 for the local calendar date of [local]. Uses the
  /// date fields only, so time of day and DST shifts do not matter.
  static int dayNumber(DateTime local) => DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).difference(DateTime.utc(2024)).inDays;

  /// The quote for the local calendar day of [local]: the same all day, and
  /// consecutive days always differ when [quotes] has more than one entry.
  static DailyQuote forDate(
    DateTime local, [
    List<DailyQuote> quotes = catalog,
  ]) => quotes[dayNumber(local) % quotes.length];
}
