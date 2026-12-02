import 'package:postgres/postgres.dart';

import '../../core/database/database.dart';

class SeedData {
  SeedData(this._db);
  final Database _db;

  Future<void> run() async {
    await _seedQuotes();
    await _seedWorkouts();
    await _seedExercises();
    await _seedMealPlans();
    await _seedRecipes();
  }

  Future<void> _seedQuotes() async {
    final result = await _db.query('SELECT count(*) FROM quotes');
    final count = result.first[0] as int;
    if (count > 0) return;

    await _db.query(r'''
      INSERT INTO quotes (text, author, category) VALUES
        ('The only bad workout is the one that didn''t happen.', 'Unknown', 'workout'),
        ('Your body can do it. It''s your mind you need to convince.', 'Unknown', 'motivation'),
        ('Fitness is not about being better than someone else. It''s about being better than you used to be.', 'Khloe Kardashian', 'fitness'),
        ('The groundwork for all happiness is good health.', 'Leigh Hunt', 'health'),
        ('Take care of your body. It''s the only place you have to live.', 'Jim Rohn', 'health'),
        ('Every workout is progress, no matter how small.', 'Unknown', 'workout'),
        ('Strong is the new beautiful.', 'Unknown', 'motivation'),
        ('Your only limit is you.', 'Unknown', 'motivation'),
        ('The pain you feel today will be the strength you feel tomorrow.', 'Arnold Schwarzenegger', 'workout'),
        ('Don''t wish for a good body, work for it.', 'Unknown', 'motivation')
    ''');
  }

  Future<void> _seedWorkouts() async {
    final result = await _db.query('SELECT count(*) FROM workouts');
    final count = result.first[0] as int;
    if (count > 0) return;

    await _db.query(r'''
      INSERT INTO workouts (name, description, duration, difficulty, category, equipment, is_public) VALUES
        ('Quick Cardio Blast', 'Get your heart pumping with this high-intensity workout.', 15, 'Intermediate', 'Cardio', ARRAY['None'], true),
        ('Strength Builder', 'Build lean muscle with this focused strength training session.', 30, 'Beginner', 'Strength', ARRAY['Dumbbells'], true),
        ('Yoga Flow', 'Relax and stretch with this gentle yoga sequence.', 20, 'Beginner', 'Flexibility', ARRAY['Yoga Mat'], true),
        ('HIIT Extreme', 'Push your limits with this high-intensity interval session.', 25, 'Advanced', 'Cardio', ARRAY['None'], true),
        ('Full Body Burn', 'Complete full-body workout targeting all major muscle groups.', 45, 'Intermediate', 'Full Body', ARRAY['Dumbbells', 'Resistance Bands'], true),
        ('Core Crusher', 'Strengthen your core with these targeted exercises.', 20, 'Intermediate', 'Core', ARRAY['Yoga Mat'], true)
    ''');
  }

  /// Exercises for the stock (seeded) workouts, keyed by workout name.
  /// Timed exercises set `seconds` (reps null); rep-based ones set `reps`
  /// (seconds null). `rest` = rest_seconds after the exercise.
  static const _exerciseSeeds = <String, List<_ExerciseSeed>>{
    'Quick Cardio Blast': [
      _ExerciseSeed(
        'Jumping Jacks',
        'Full-body warm-up at a steady pace.',
        'Cardio',
        seconds: 45,
        rest: 15,
      ),
      _ExerciseSeed(
        'High Knees',
        'Drive the knees up to hip height, pump the arms.',
        'Cardio',
        seconds: 40,
        rest: 20,
      ),
      _ExerciseSeed(
        'Butt Kicks',
        'Jog in place bringing the heels to the glutes.',
        'Cardio',
        seconds: 40,
        rest: 20,
      ),
      _ExerciseSeed(
        'Skater Jumps',
        'Leap side to side, landing softly on one leg.',
        'Cardio',
        seconds: 40,
        rest: 20,
      ),
      _ExerciseSeed(
        'Mountain Climbers',
        'From a high plank, alternate knees to chest quickly.',
        'Cardio',
        seconds: 40,
        rest: 20,
      ),
    ],
    'Strength Builder': [
      _ExerciseSeed(
        'Goblet Squat',
        'Hold a dumbbell at the chest, squat to parallel.',
        'Strength',
        reps: 12,
        rest: 60,
      ),
      _ExerciseSeed(
        'Dumbbell Bench Press',
        'Press both dumbbells up from chest level.',
        'Strength',
        reps: 10,
        rest: 60,
      ),
      _ExerciseSeed(
        'Bent-Over Dumbbell Row',
        'Hinge at the hips, row the dumbbells to the ribs.',
        'Strength',
        reps: 10,
        rest: 60,
      ),
      _ExerciseSeed(
        'Dumbbell Shoulder Press',
        'Press overhead without arching the lower back.',
        'Strength',
        reps: 10,
        rest: 60,
      ),
      _ExerciseSeed(
        'Romanian Deadlift',
        'Hinge with soft knees, dumbbells close to the legs.',
        'Strength',
        reps: 12,
        rest: 60,
      ),
      _ExerciseSeed(
        'Dumbbell Bicep Curl',
        'Curl with elbows fixed at your sides.',
        'Strength',
        reps: 12,
        rest: 45,
      ),
    ],
    'Yoga Flow': [
      _ExerciseSeed(
        "Child's Pose",
        'Sit back on the heels, arms extended, breathe deeply.',
        'Flexibility',
        seconds: 60,
        rest: 10,
      ),
      _ExerciseSeed(
        'Cat-Cow',
        'Alternate arching and rounding the spine with the breath.',
        'Flexibility',
        seconds: 60,
        rest: 10,
      ),
      _ExerciseSeed(
        'Downward Dog',
        'Hips high, press the heels toward the floor.',
        'Flexibility',
        seconds: 60,
        rest: 10,
      ),
      _ExerciseSeed(
        'Warrior II',
        'Front knee over ankle, arms long; switch sides halfway.',
        'Flexibility',
        seconds: 60,
        rest: 10,
      ),
      _ExerciseSeed(
        'Seated Forward Fold',
        'Lengthen the spine and fold over the legs.',
        'Flexibility',
        seconds: 60,
        rest: 10,
      ),
      _ExerciseSeed(
        'Supine Twist',
        'Knees to one side, shoulders on the mat; switch sides.',
        'Flexibility',
        seconds: 60,
        rest: 0,
      ),
    ],
    'HIIT Extreme': [
      _ExerciseSeed(
        'Burpees',
        'Squat, kick back to plank, push-up, jump up.',
        'Cardio',
        seconds: 40,
        rest: 20,
      ),
      _ExerciseSeed(
        'Jump Squats',
        'Squat deep and explode upward, land softly.',
        'Cardio',
        seconds: 40,
        rest: 20,
      ),
      _ExerciseSeed(
        'Plank Jacks',
        'In a plank, jump the feet out and in.',
        'Cardio',
        seconds: 40,
        rest: 20,
      ),
      _ExerciseSeed(
        'Tuck Jumps',
        'Jump and pull the knees toward the chest.',
        'Cardio',
        seconds: 30,
        rest: 30,
      ),
      _ExerciseSeed(
        'Sprint in Place',
        'Maximum-effort running on the spot.',
        'Cardio',
        seconds: 30,
        rest: 30,
      ),
      _ExerciseSeed(
        'Push-Up to Shoulder Tap',
        'Push-up, then tap each shoulder.',
        'Strength',
        seconds: 40,
        rest: 20,
      ),
    ],
    'Full Body Burn': [
      _ExerciseSeed(
        'Dumbbell Thruster',
        'Front squat into an overhead press in one motion.',
        'Full Body',
        reps: 12,
        rest: 45,
      ),
      _ExerciseSeed(
        'Reverse Lunge',
        'Step back and lower the back knee; alternate legs.',
        'Strength',
        reps: 12,
        rest: 45,
      ),
      _ExerciseSeed(
        'Resistance Band Row',
        'Anchor the band, pull the handles to the ribs.',
        'Strength',
        reps: 15,
        rest: 45,
      ),
      _ExerciseSeed(
        'Push-Ups',
        'Body in a straight line, chest to the floor.',
        'Strength',
        reps: 12,
        rest: 45,
      ),
      _ExerciseSeed(
        'Band Pull-Apart',
        'Arms straight, pull the band apart to the chest.',
        'Strength',
        reps: 15,
        rest: 30,
      ),
      _ExerciseSeed(
        'Renegade Row',
        'In a plank on dumbbells, row one arm at a time.',
        'Full Body',
        reps: 10,
        rest: 45,
      ),
      _ExerciseSeed(
        'Plank',
        'Forearms down, brace the core, hold.',
        'Core',
        seconds: 45,
        rest: 30,
      ),
    ],
    'Core Crusher': [
      _ExerciseSeed(
        'Crunches',
        'Lift the shoulders off the mat, lower slowly.',
        'Core',
        reps: 20,
        rest: 20,
      ),
      _ExerciseSeed(
        'Bicycle Crunches',
        'Elbow to opposite knee, alternating.',
        'Core',
        reps: 20,
        rest: 20,
      ),
      _ExerciseSeed(
        'Leg Raises',
        'Lower back pressed down, raise straight legs.',
        'Core',
        reps: 15,
        rest: 20,
      ),
      _ExerciseSeed(
        'Russian Twists',
        'Lean back slightly and rotate side to side.',
        'Core',
        reps: 20,
        rest: 20,
      ),
      _ExerciseSeed(
        'Plank',
        'Forearms down, brace the core, hold.',
        'Core',
        seconds: 45,
        rest: 20,
      ),
      _ExerciseSeed(
        'Side Plank',
        'Stack the feet, hips high; switch sides halfway.',
        'Core',
        seconds: 40,
        rest: 0,
      ),
    ],
  };

  /// Adds exercises to stock workouts that have none.
  ///
  /// Idempotent: a workout that already has exercises is skipped, so restarts
  /// never duplicate rows. Only public, system-owned (`user_id IS NULL`)
  /// workouts whose name matches a seed are touched; user data is never
  /// modified. This also back-fills databases seeded before exercise seeds
  /// existed.
  Future<void> _seedExercises() async {
    await _db.transaction((tx) async {
      // Serialize concurrent server starts on the same database.
      await tx.execute(
        "SELECT pg_advisory_xact_lock(hashtext('fitmotiv_seed_exercises'))",
      );

      for (final entry in _exerciseSeeds.entries) {
        final workouts = await tx.execute(
          Sql.named('''
            SELECT w.id FROM workouts w
            WHERE w.name = @name AND w.user_id IS NULL AND w.is_public = true
              AND NOT EXISTS (SELECT 1 FROM exercises e WHERE e.workout_id = w.id)
          '''),
          parameters: {'name': entry.key},
        );

        for (final row in workouts) {
          final workoutId = row[0] as String;
          for (final (index, exercise) in entry.value.indexed) {
            await tx.execute(
              Sql.named('''
                INSERT INTO exercises
                  (workout_id, name, description, category, seconds, reps, rest_seconds, sort_order)
                VALUES
                  (@workout_id, @name, @description, @category, @seconds::int, @reps::int, @rest_seconds, @sort_order)
              '''),
              parameters: {
                'workout_id': workoutId,
                'name': exercise.name,
                'description': exercise.description,
                'category': exercise.category,
                'seconds': exercise.seconds,
                'reps': exercise.reps,
                'rest_seconds': exercise.rest,
                'sort_order': index + 1,
              },
            );
          }
        }
      }
    });
  }

  Future<void> _seedMealPlans() async {
    final result = await _db.query('SELECT count(*) FROM meal_plans');
    final count = result.first[0] as int;
    if (count > 0) return;

    await _db.query(r'''
      INSERT INTO meal_plans (title, description, calories, icon, badge_text, is_recommended) VALUES
        ('Plan Para Bajar de Peso', 'Plan de alimentación balanceado diseñado para perder grasa de forma saludable.', '1,500 - 1,800 kcal', 'restaurant', '7 días', true),
        ('Plan Ganancia Muscular', 'Plan alto en proteínas para apoyar el crecimiento muscular.', '2,500 - 3,000 kcal', 'fitness_center', 'Avanzado', false),
        ('Plan Keto', 'Dieta cetogénica baja en carbohidratos para una rápida quema de grasa.', '1,800 - 2,200 kcal', 'eco', 'Popular', false)
    ''');
  }

  Future<void> _seedRecipes() async {
    final result = await _db.query('SELECT count(*) FROM recipes');
    final count = result.first[0] as int;
    if (count > 0) return;

    await _db.query(r'''
      INSERT INTO recipes (title, description, time, calories, category, rating) VALUES
        ('Tostada de Aguacate', 'Un desayuno nutritivo y delicioso para empezar bien el día.', '15 min', '320 kcal', 'Vegano', 4.8),
        ('Ensalada de Quinoa', 'Rica en proteínas y fibra, perfecta para después del entrenamiento.', '20 min', '450 kcal', 'Vegano', 4.6),
        ('Batido de Frutos Rojos', 'Antioxidantes naturales en un batido refrescante.', '5 min', '250 kcal', 'Vegano', 4.9),
        ('Salmón a la Parrilla', 'Rico en omega-3 con vegetales asados.', '25 min', '550 kcal', 'Alta Proteína', 4.7)
    ''');
  }
}

class _ExerciseSeed {
  const _ExerciseSeed(
    this.name,
    this.description,
    this.category, {
    required this.rest,
    this.seconds,
    this.reps,
  }) : assert(
         (seconds == null) != (reps == null),
         'An exercise is either timed or rep-based',
       );

  final String name;
  final String description;
  final String category;
  final int? seconds;
  final int? reps;
  final int rest;
}
