/// Reviewed English and Spanish text for the built-in routine catalog
/// (`backend/lib/database/seeds/seed_data.dart`).
///
/// The API serves the seeded catalog in English. Entries are keyed by the
/// English seed name, which also stays the identity stored in session
/// history; workout and exercise IDs are never changed. A description is
/// only replaced when the API text still matches the English source below,
/// so edited or user-created text is shown as-is (English fallback).
library;

/// One catalog entry: English source and its Spanish translation.
class CatalogEntry {
  const CatalogEntry({
    required this.es,
    this.description = '',
    this.descriptionEs = '',
  });

  /// Spanish name.
  final String es;

  /// English source description (as seeded).
  final String description;

  /// Spanish description.
  final String descriptionEs;
}

abstract final class BuiltinCatalog {
  /// Languages with catalog text. English is the API's own language.
  static const translated = {'es'};

  static const workouts = <String, CatalogEntry>{
    'Quick Cardio Blast': CatalogEntry(
      es: 'Cardio exprés',
      description: 'Get your heart pumping with this high-intensity workout.',
      descriptionEs:
          'Acelera tu corazón con este entrenamiento de alta intensidad.',
    ),
    'Strength Builder': CatalogEntry(
      es: 'Constructor de fuerza',
      description:
          'Build lean muscle with this focused strength training session.',
      descriptionEs: 'Desarrolla músculo con esta sesión enfocada en fuerza.',
    ),
    'Yoga Flow': CatalogEntry(
      es: 'Yoga fluido',
      description: 'Relax and stretch with this gentle yoga sequence.',
      descriptionEs: 'Relájate y estírate con esta suave secuencia de yoga.',
    ),
    'HIIT Extreme': CatalogEntry(
      es: 'HIIT extremo',
      description:
          'Push your limits with this high-intensity interval session.',
      descriptionEs:
          'Supera tus límites con esta sesión de intervalos de alta intensidad.',
    ),
    'Full Body Burn': CatalogEntry(
      es: 'Cuerpo completo intenso',
      description:
          'Complete full-body workout targeting all major muscle groups.',
      descriptionEs:
          'Entrenamiento completo para todos los grupos musculares principales.',
    ),
    'Core Crusher': CatalogEntry(
      es: 'Abdomen de acero',
      description: 'Strengthen your core with these targeted exercises.',
      descriptionEs: 'Fortalece tu abdomen y zona media con estos ejercicios.',
    ),
  };

  static const exercises = <String, CatalogEntry>{
    'Jumping Jacks': CatalogEntry(
      es: 'Saltos de tijera',
      description: 'Full-body warm-up at a steady pace.',
      descriptionEs: 'Calentamiento de cuerpo completo a ritmo constante.',
    ),
    'High Knees': CatalogEntry(
      es: 'Rodillas arriba',
      description: 'Drive the knees up to hip height, pump the arms.',
      descriptionEs:
          'Sube las rodillas a la altura de la cadera y mueve los brazos.',
    ),
    'Butt Kicks': CatalogEntry(
      es: 'Talones a los glúteos',
      description: 'Jog in place bringing the heels to the glutes.',
      descriptionEs: 'Trota en tu lugar llevando los talones a los glúteos.',
    ),
    'Skater Jumps': CatalogEntry(
      es: 'Saltos de patinador',
      description: 'Leap side to side, landing softly on one leg.',
      descriptionEs: 'Salta de lado a lado y cae suavemente sobre una pierna.',
    ),
    'Mountain Climbers': CatalogEntry(
      es: 'Escaladores',
      description: 'From a high plank, alternate knees to chest quickly.',
      descriptionEs:
          'Desde plancha alta, lleva las rodillas al pecho alternando rápido.',
    ),
    'Goblet Squat': CatalogEntry(
      es: 'Sentadilla goblet',
      description: 'Hold a dumbbell at the chest, squat to parallel.',
      descriptionEs:
          'Sostén una mancuerna frente al pecho y baja hasta que los muslos queden paralelos al suelo.',
    ),
    'Dumbbell Bench Press': CatalogEntry(
      es: 'Press de pecho con mancuernas',
      description: 'Press both dumbbells up from chest level.',
      descriptionEs:
          'Empuja ambas mancuernas hacia arriba desde la altura del pecho.',
    ),
    'Bent-Over Dumbbell Row': CatalogEntry(
      es: 'Remo inclinado con mancuernas',
      description: 'Hinge at the hips, row the dumbbells to the ribs.',
      descriptionEs:
          'Inclínate desde la cadera y lleva las mancuernas hacia las costillas.',
    ),
    'Dumbbell Shoulder Press': CatalogEntry(
      es: 'Press de hombros con mancuernas',
      description: 'Press overhead without arching the lower back.',
      descriptionEs: 'Empuja sobre la cabeza sin arquear la espalda baja.',
    ),
    'Romanian Deadlift': CatalogEntry(
      es: 'Peso muerto rumano',
      description: 'Hinge with soft knees, dumbbells close to the legs.',
      descriptionEs:
          'Inclínate desde la cadera con las rodillas ligeramente flexionadas y las mancuernas cerca de las piernas.',
    ),
    'Dumbbell Bicep Curl': CatalogEntry(
      es: 'Curl de bíceps con mancuernas',
      description: 'Curl with elbows fixed at your sides.',
      descriptionEs: 'Flexiona los brazos con los codos fijos a los costados.',
    ),
    'Child\'s Pose': CatalogEntry(
      es: 'Postura del niño',
      description: 'Sit back on the heels, arms extended, breathe deeply.',
      descriptionEs:
          'Siéntate sobre los talones, estira los brazos y respira profundo.',
    ),
    'Cat-Cow': CatalogEntry(
      es: 'Gato-vaca',
      description: 'Alternate arching and rounding the spine with the breath.',
      descriptionEs:
          'Alterna arquear y redondear la espalda al ritmo de la respiración.',
    ),
    'Downward Dog': CatalogEntry(
      es: 'Perro boca abajo',
      description: 'Hips high, press the heels toward the floor.',
      descriptionEs: 'Cadera arriba; empuja los talones hacia el suelo.',
    ),
    'Warrior II': CatalogEntry(
      es: 'Guerrero II',
      description: 'Front knee over ankle, arms long; switch sides halfway.',
      descriptionEs:
          'Rodilla delantera sobre el tobillo y brazos extendidos; cambia de lado a la mitad.',
    ),
    'Seated Forward Fold': CatalogEntry(
      es: 'Flexión hacia adelante sentado',
      description: 'Lengthen the spine and fold over the legs.',
      descriptionEs: 'Alarga la columna e inclínate sobre las piernas.',
    ),
    'Supine Twist': CatalogEntry(
      es: 'Torsión boca arriba',
      description: 'Knees to one side, shoulders on the mat; switch sides.',
      descriptionEs:
          'Rodillas hacia un lado y hombros sobre la colchoneta; cambia de lado.',
    ),
    'Burpees': CatalogEntry(
      es: 'Burpees',
      description: 'Squat, kick back to plank, push-up, jump up.',
      descriptionEs:
          'Agáchate, lleva los pies atrás a plancha, haz una lagartija y salta.',
    ),
    'Jump Squats': CatalogEntry(
      es: 'Sentadillas con salto',
      description: 'Squat deep and explode upward, land softly.',
      descriptionEs:
          'Baja en sentadilla profunda, salta con fuerza y cae suavemente.',
    ),
    'Plank Jacks': CatalogEntry(
      es: 'Plancha con saltos',
      description: 'In a plank, jump the feet out and in.',
      descriptionEs: 'En plancha, abre y cierra los pies con un salto.',
    ),
    'Tuck Jumps': CatalogEntry(
      es: 'Saltos de rodillas al pecho',
      description: 'Jump and pull the knees toward the chest.',
      descriptionEs: 'Salta y lleva las rodillas hacia el pecho.',
    ),
    'Sprint in Place': CatalogEntry(
      es: 'Sprint en tu lugar',
      description: 'Maximum-effort running on the spot.',
      descriptionEs: 'Corre en tu lugar al máximo esfuerzo.',
    ),
    'Push-Up to Shoulder Tap': CatalogEntry(
      es: 'Lagartija con toque de hombro',
      description: 'Push-up, then tap each shoulder.',
      descriptionEs: 'Haz una lagartija y luego toca cada hombro.',
    ),
    'Dumbbell Thruster': CatalogEntry(
      es: 'Thruster con mancuernas',
      description: 'Front squat into an overhead press in one motion.',
      descriptionEs:
          'Sentadilla frontal y press sobre la cabeza en un solo movimiento.',
    ),
    'Reverse Lunge': CatalogEntry(
      es: 'Zancada hacia atrás',
      description: 'Step back and lower the back knee; alternate legs.',
      descriptionEs:
          'Da un paso atrás y baja la rodilla trasera; alterna las piernas.',
    ),
    'Resistance Band Row': CatalogEntry(
      es: 'Remo con banda elástica',
      description: 'Anchor the band, pull the handles to the ribs.',
      descriptionEs: 'Ancla la banda y lleva las manijas hacia las costillas.',
    ),
    'Push-Ups': CatalogEntry(
      es: 'Lagartijas',
      description: 'Body in a straight line, chest to the floor.',
      descriptionEs: 'Cuerpo en línea recta, baja el pecho hasta el suelo.',
    ),
    'Band Pull-Apart': CatalogEntry(
      es: 'Apertura con banda',
      description: 'Arms straight, pull the band apart to the chest.',
      descriptionEs: 'Con los brazos rectos, separa la banda hasta el pecho.',
    ),
    'Renegade Row': CatalogEntry(
      es: 'Remo renegado',
      description: 'In a plank on dumbbells, row one arm at a time.',
      descriptionEs: 'En plancha sobre mancuernas, rema con un brazo a la vez.',
    ),
    'Plank': CatalogEntry(
      es: 'Plancha',
      description: 'Forearms down, brace the core, hold.',
      descriptionEs:
          'Antebrazos en el suelo, abdomen firme; mantén la posición.',
    ),
    'Crunches': CatalogEntry(
      es: 'Abdominales',
      description: 'Lift the shoulders off the mat, lower slowly.',
      descriptionEs: 'Despega los hombros de la colchoneta y baja despacio.',
    ),
    'Bicycle Crunches': CatalogEntry(
      es: 'Abdominales de bicicleta',
      description: 'Elbow to opposite knee, alternating.',
      descriptionEs: 'Lleva el codo a la rodilla contraria, alternando.',
    ),
    'Leg Raises': CatalogEntry(
      es: 'Elevación de piernas',
      description: 'Lower back pressed down, raise straight legs.',
      descriptionEs: 'Espalda baja pegada al suelo; sube las piernas rectas.',
    ),
    'Russian Twists': CatalogEntry(
      es: 'Giros rusos',
      description: 'Lean back slightly and rotate side to side.',
      descriptionEs: 'Inclínate un poco hacia atrás y gira de lado a lado.',
    ),
    'Side Plank': CatalogEntry(
      es: 'Plancha lateral',
      description: 'Stack the feet, hips high; switch sides halfway.',
      descriptionEs: 'Pies juntos y cadera arriba; cambia de lado a la mitad.',
    ),
  };

  /// Equipment values (stable identifiers sent by the API).
  static const equipment = <String, String>{
    'None': 'Ninguno',
    'Dumbbells': 'Mancuernas',
    'Yoga Mat': 'Colchoneta de yoga',
    'Resistance Bands': 'Bandas elásticas',
  };

  static bool _translates(String languageCode) =>
      translated.contains(languageCode);

  static String _name(
    Map<String, CatalogEntry> table,
    String name,
    String languageCode,
  ) {
    if (!_translates(languageCode)) return name;
    return table[name.trim()]?.es ?? name;
  }

  static String _description(
    Map<String, CatalogEntry> table,
    String name,
    String description,
    String languageCode,
  ) {
    if (!_translates(languageCode)) return description;
    final entry = table[name.trim()];
    if (entry == null || entry.descriptionEs.isEmpty) return description;
    return entry.description == description.trim()
        ? entry.descriptionEs
        : description;
  }

  /// Workout name in [languageCode]; unknown names are returned unchanged.
  static String workoutName(String name, String languageCode) =>
      _name(workouts, name, languageCode);

  static String workoutDescription(
    String name,
    String description,
    String languageCode,
  ) => _description(workouts, name, description, languageCode);

  static String exerciseName(String name, String languageCode) =>
      _name(exercises, name, languageCode);

  static String exerciseDescription(
    String name,
    String description,
    String languageCode,
  ) => _description(exercises, name, description, languageCode);

  static String equipmentName(String value, String languageCode) {
    if (!_translates(languageCode)) return value;
    return equipment[value.trim()] ?? value;
  }
}
