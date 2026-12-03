// Built-in routine catalog translations: completeness against the backend
// seed, English fallback, stable identifiers and session history identity.
import 'dart:io';

import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/features/routines/data/workout_api_datasource.dart';
import 'package:fit_motiv/features/routines/domain/builtin_catalog.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fakes.dart';

/// Names and descriptions seeded by the backend (the API's English source).
({
  Map<String, String> workouts,
  Map<String, String> exercises,
  Set<String> equipment,
})
_seed() {
  final src = File(
    'backend/lib/database/seeds/seed_data.dart',
  ).readAsStringSync();
  final workoutsSql = src.substring(
    src.indexOf('INSERT INTO workouts'),
    src.indexOf('_exerciseSeeds'),
  );
  final workouts = {
    for (final m in RegExp(
      r"\('((?:[^']|'')+)', '((?:[^']|'')+)', \d+, '\w+', '[\w ]+', ARRAY\[([^\]]*)\]",
    ).allMatches(workoutsSql))
      m[1]!.replaceAll("''", "'"): m[2]!.replaceAll("''", "'"),
  };
  final equipment = {
    for (final m in RegExp(r'ARRAY\[([^\]]*)\]').allMatches(workoutsSql))
      for (final e in RegExp(r"'([^']+)'").allMatches(m[1]!)) e[1]!,
  };
  final exercises = <String, String>{};
  for (final m in RegExp(
    r"""_ExerciseSeed\(\s*(['"])(.+?)\1,\s*'(.+?)',""",
    dotAll: true,
  ).allMatches(src)) {
    exercises.putIfAbsent(m[2]!, () => m[3]!);
  }
  return (workouts: workouts, exercises: exercises, equipment: equipment);
}

const _system = Workout(
  id: 'w-1',
  name: 'Quick Cardio Blast',
  description: 'Get your heart pumping with this high-intensity workout.',
  durationMinutes: 15,
  difficulty: 'Intermediate',
  category: 'Cardio',
  equipment: ['None'],
  exercises: [
    Exercise(
      id: 'e-1',
      name: 'Jumping Jacks',
      description: 'Full-body warm-up at a steady pace.',
      seconds: 3,
      restSeconds: 0,
    ),
    Exercise(id: 'e-2', name: 'My own move', description: 'Custom text'),
  ],
);

void main() {
  group('catalog covers the seeded built-in content', () {
    final seed = _seed();

    test('seed parsing found the catalog', () {
      expect(seed.workouts, hasLength(6));
      expect(seed.exercises, hasLength(35));
      expect(seed.equipment, {
        'None',
        'Dumbbells',
        'Yoga Mat',
        'Resistance Bands',
      });
    });

    test('every workout, exercise and equipment value has Spanish', () {
      expect(BuiltinCatalog.workouts.keys.toSet(), seed.workouts.keys.toSet());
      expect(
        BuiltinCatalog.exercises.keys.toSet(),
        seed.exercises.keys.toSet(),
      );
      expect(BuiltinCatalog.equipment.keys.toSet(), seed.equipment);
      for (final table in [BuiltinCatalog.workouts, BuiltinCatalog.exercises]) {
        for (final e in table.values) {
          expect(e.es.trim(), isNotEmpty);
          expect(e.descriptionEs.trim(), isNotEmpty);
        }
      }
    });

    test('English source text matches the seed exactly', () {
      for (final MapEntry(:key, :value) in seed.workouts.entries) {
        expect(BuiltinCatalog.workouts[key]!.description, value, reason: key);
      }
      for (final MapEntry(:key, :value) in seed.exercises.entries) {
        expect(BuiltinCatalog.exercises[key]!.description, value, reason: key);
      }
    });
  });

  group('Workout.localized', () {
    test('Spanish replaces built-in text and keeps identifiers', () {
      final es = _system.localized('es');
      expect(es.id, 'w-1');
      expect(es.name, 'Cardio exprés');
      expect(es.sourceName, 'Quick Cardio Blast');
      expect(
        es.description,
        'Acelera tu corazón con este entrenamiento de alta intensidad.',
      );
      // Stable identifiers stay as the API sent them.
      expect(es.category, 'Cardio');
      expect(es.difficulty, 'Intermediate');
      expect(es.equipment, ['None']);
      expect(es.exercises.map((e) => e.id), ['e-1', 'e-2']);
      expect(es.exercises.first.name, 'Saltos de tijera');
      expect(es.exercises.first.seconds, 3);
      expect(
        es.exercises.first.description,
        'Calentamiento de cuerpo completo a ritmo constante.',
      );
    });

    test('missing translations fall back to the English text', () {
      final es = _system.localized('es');
      expect(es.exercises.last.name, 'My own move');
      expect(es.exercises.last.description, 'Custom text');
    });

    test('an edited description is not replaced', () {
      const edited = Workout(
        id: 'w',
        name: 'Yoga Flow',
        description: 'New text from the server',
      );
      final es = edited.localized('es');
      expect(es.name, 'Yoga fluido');
      expect(es.description, 'New text from the server');
    });

    test('English and unsupported languages keep the API text', () {
      for (final code in ['en', 'fr']) {
        final w = _system.localized(code);
        expect(w.name, 'Quick Cardio Blast');
        expect(w.exercises.first.name, 'Jumping Jacks');
      }
    });

    test('user-created workouts are never translated', () {
      final mine = Workout.fromJson({
        'id': 'w-9',
        'user_id': 'u-1',
        'name': 'Yoga Flow',
        'description': 'Relax and stretch with this gentle yoga sequence.',
      });
      expect(mine.isBuiltIn, isFalse);
      final es = mine.localized('es');
      expect(es.name, 'Yoga Flow');
      expect(
        es.description,
        'Relax and stretch with this gentle yoga sequence.',
      );
    });

    test('history names translate only for catalog names', () {
      expect(
        BuiltinCatalog.workoutName('Quick Cardio Blast', 'es'),
        'Cardio exprés',
      );
      expect(BuiltinCatalog.workoutName('Morning Run', 'es'), 'Morning Run');
      expect(
        BuiltinCatalog.workoutName('Quick Cardio Blast', 'en'),
        'Quick Cardio Blast',
      );
      expect(BuiltinCatalog.equipmentName('Dumbbells', 'es'), 'Mancuernas');
      expect(BuiltinCatalog.equipmentName('Kettlebell', 'es'), 'Kettlebell');
    });
  });

  test(
    'datasource localizes with the language the request was sent in',
    () async {
      var language = 'es';
      final adapter = FakeHttpAdapter((o) async {
        // The app language changes while the request is in flight.
        language = 'en';
        return jsonBody(200, {
          'success': true,
          'data': {
            'id': 'w-1',
            'user_id': null,
            'name': 'Core Crusher',
            'description':
                'Strengthen your core with these targeted exercises.',
          },
        });
      });
      final ds = WorkoutApiDatasource(
        ApiClient(fakeDio(adapter)),
        languageCode: () => language,
      );
      final w = await ds.getWorkout('w-1');
      expect(w.name, 'Abdomen de acero');
      expect(w.sourceName, 'Core Crusher');
    },
  );

  testWidgets('completing a Spanish workout logs the English catalog name', (
    tester,
  ) async {
    final progress = FakeProgressRepository();
    final controller = WorkoutSessionController(
      workout: _system.localized('es'),
      progress: progress,
    )..start();
    addTearDown(controller.dispose);
    expect(controller.current.name, 'Saltos de tijera');
    await tester.pump(const Duration(seconds: 3));
    controller.advance();
    await tester.pump();
    expect(controller.phase, WorkoutPhase.completed);
    expect(controller.saveState, SaveState.saved);
    expect(
      progress.loggedSessions.single,
      startsWith('w-1|Quick Cardio Blast|'),
    );
  });
}
