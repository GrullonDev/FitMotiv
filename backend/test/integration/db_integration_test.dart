// DB-backed integration tests.
//
// DESTRUCTIVE: drops and recreates the `public` schema of the target
// database. Point it only at a dedicated, disposable test database.
//
// Runs only when TEST_DB_HOST, TEST_DB_PORT, TEST_DB_NAME and TEST_DB_USER
// are ALL set explicitly (TEST_DB_PASSWORD is optional). There are no
// defaults: a partially configured run is skipped rather than risk hitting a
// developer's real PostgreSQL (e.g. localhost:5432).
//
//   TEST_DB_HOST=127.0.0.1 TEST_DB_PORT=55432 TEST_DB_NAME=fitmotiv_test_db \
//   TEST_DB_USER=fitmotiv_test TEST_DB_PASSWORD=... dart test test/integration
//
// The connecting role must own the database (to recreate the schema and
// create the pgcrypto extension).
@Tags(['integration'])
library;

import 'dart:io';

import 'package:test/test.dart';

import '../../lib/core/config/env.dart';
import '../../lib/core/database/database.dart';
import '../../lib/core/database/migrator.dart';
import '../../lib/core/utils/api_exception.dart';
import '../../lib/core/utils/request_helpers.dart' show Pagination;
import '../../lib/database/seeds/seed_data.dart';
import '../../lib/features/auth/data/auth_repository.dart';
import '../../lib/features/nutrition/data/nutrition_repository.dart';
import '../../lib/features/progress/data/progress_repository.dart';
import '../../lib/features/quotes/data/quotes_repository.dart';
import '../../lib/features/users/data/users_repository.dart';
import '../../lib/features/workouts/data/workouts_repository.dart';

final _env = Platform.environment;
const _requiredVars = [
  'TEST_DB_HOST',
  'TEST_DB_PORT',
  'TEST_DB_NAME',
  'TEST_DB_USER',
];
final _missing = [
  for (final key in _requiredVars)
    if ((_env[key] ?? '').trim().isEmpty) key,
];
final String? _skip = _missing.isEmpty
    ? null
    : 'Destructive DB integration tests disabled: set ${_missing.join(', ')} '
          '(all of ${_requiredVars.join(', ')} are required; no defaults)';

const _password = 'Passw0rdTest';

void main() {
  late Database db;
  late AuthRepository auth;

  setUpAll(() async {
    if (_skip != null) return;
    Env.loadFromMap({
      'JWT_SECRET': 'integration-secret-0123456789-abcdefghijklmnop',
      'DB_HOST': _env['TEST_DB_HOST']!.trim(),
      'DB_PORT': _env['TEST_DB_PORT']!.trim(),
      'DB_NAME': _env['TEST_DB_NAME']!.trim(),
      'DB_USER': _env['TEST_DB_USER']!.trim(),
      'DB_PASSWORD': _env['TEST_DB_PASSWORD'] ?? '',
      'DB_POOL_SIZE': '4',
      'MAX_LOGIN_ATTEMPTS': '3',
      'LOGIN_LOCKOUT_MINUTES': '15',
    });
    Env.validate();
    db = Database.instance;
    await db.initialize();
    await db.query('DROP SCHEMA IF EXISTS public CASCADE');
    await db.query('CREATE SCHEMA public');
    auth = AuthRepository(db);
  });

  tearDownAll(() async {
    if (_skip != null) return;
    await db.close();
    Env.reset();
  });

  Future<String> userIdFor(String email) async {
    final r = await db.query(
      'SELECT id FROM users WHERE email = @e',
      parameters: {'e': email},
    );
    return r.first[0] as String;
  }

  Future<String> registerUser(String email, {String username = ''}) async {
    await auth.register(
      email: email,
      password: _password,
      fullName: 'Test User',
      username: username,
    );
    return userIdFor(email.toLowerCase());
  }

  group('migrations & seeds', () {
    test('apply on a clean schema and are idempotent', () async {
      await Migrator(db).run();
      await Migrator(db).run();
      final applied = await db.query('SELECT count(*) FROM _migrations');
      expect(applied.first[0], 6);

      await SeedData(db).run();
      await SeedData(db).run(); // no duplicates
      final quotes = await db.query('SELECT count(*) FROM quotes');
      final quoteCount = quotes.first[0]! as int;
      expect(quoteCount, greaterThan(0));
      final again = await QuotesRepository(db).getQuotes(
        pagination: const Pagination(limit: 100, offset: 0),
      );
      expect(again.length, quoteCount);
    });

    test('exercise seeds: every stock workout, ordered, idempotent, '
        'back-fills, never touches user workouts', () async {
      final repo = WorkoutsRepository(db);
      Future<int> exerciseCount() async =>
          (await db.query('SELECT count(*) FROM exercises')).first[0]! as int;

      final perWorkout = await db.query('''
        SELECT w.name, count(e.id), min(e.sort_order), max(e.sort_order)
        FROM workouts w LEFT JOIN exercises e ON e.workout_id = w.id
        WHERE w.user_id IS NULL GROUP BY w.name
      ''');
      expect(perWorkout, hasLength(6));
      for (final row in perWorkout) {
        final count = row[1]! as int;
        expect(count, greaterThanOrEqualTo(5), reason: '${row[0]}');
        expect(row[2], 1, reason: '${row[0]} sort_order starts at 1');
        expect(row[3], count, reason: '${row[0]} sort_order is contiguous');
      }
      // Each exercise is either timed or rep-based.
      final invalid = await db.query(
        'SELECT count(*) FROM exercises WHERE (seconds IS NULL) = (reps IS NULL)',
      );
      expect(invalid.first[0], 0);

      final total = await exerciseCount();
      await SeedData(db).run();
      expect(
        await exerciseCount(),
        total,
        reason: 'restart must not duplicate',
      );

      // A user-owned workout that happens to share a stock name stays empty.
      final owner = await db.query(
        "INSERT INTO users (email, password_hash) VALUES ('seed-owner@example.com', 'x') RETURNING id",
      );
      final userWorkout = await db.query(
        "INSERT INTO workouts (user_id, name, is_public) VALUES (@u, 'Core Crusher', true) RETURNING id",
        parameters: {'u': owner.first[0]},
      );
      // Simulate a DB seeded before exercise seeds existed.
      final yoga = await db.query(
        "SELECT id FROM workouts WHERE name = 'Yoga Flow' AND user_id IS NULL",
      );
      final yogaId = yoga.first[0]! as String;
      await db.query(
        'DELETE FROM exercises WHERE workout_id = @id',
        parameters: {'id': yogaId},
      );

      await SeedData(db).run();
      expect(
        await exerciseCount(),
        total,
        reason: 'only Yoga Flow back-filled',
      );
      final userExercises = await db.query(
        'SELECT count(*) FROM exercises WHERE workout_id = @id',
        parameters: {'id': userWorkout.first[0]},
      );
      expect(userExercises.first[0], 0);
      await db.query(
        'DELETE FROM workouts WHERE id = @id',
        parameters: {'id': userWorkout.first[0]},
      );
      await db.query(
        'DELETE FROM users WHERE id = @id',
        parameters: {'id': owner.first[0]},
      );

      // API shape used by GET /api/v1/workouts/{id}.
      final workout = await repo.getWorkoutById(yogaId);
      final exercises = workout!['exercises'] as List<dynamic>;
      expect(exercises, isNotEmpty);
      final first = exercises.first as Map<String, dynamic>;
      expect(first.keys.toSet(), {
        'id',
        'name',
        'description',
        'category',
        'seconds',
        'reps',
        'rest_seconds',
        'sort_order',
        'image_url',
      });
      expect(first['name'], "Child's Pose");
      expect(first['seconds'], 60);
      expect(first['reps'], isNull);
      expect(first['sort_order'], 1);
      expect(
        exercises.map((e) => (e as Map<String, dynamic>)['sort_order']),
        orderedEquals(List.generate(exercises.length, (i) => i + 1)),
      );
    });
  }, skip: _skip);

  group('auth', () {
    test('register is enumeration-safe and login issues tokens', () async {
      await registerUser('Alice@Example.com', username: 'alice');
      final dup = await auth.register(
        email: 'alice@example.com',
        password: _password,
        fullName: 'Someone Else',
      );
      expect(dup['message'], AuthRepository.registerMessage);

      final tokens = await auth.login(
        email: 'ALICE@example.com',
        password: _password,
      );
      expect(tokens['access_token'], isA<String>());
      expect(tokens['refresh_token'], isA<String>());
      expect(tokens['token_type'], 'bearer');
    });

    test('username conflict -> ConflictException and no orphan user', () async {
      await expectLater(
        auth.register(
          email: 'bob@example.com',
          password: _password,
          fullName: 'Bob',
          username: 'alice',
        ),
        throwsA(isA<ConflictException>()),
      );
      final r = await db.query(
        "SELECT count(*) FROM users WHERE email = 'bob@example.com'",
      );
      expect(r.first[0], 0, reason: 'transaction must roll back');
    });

    test('two logins in the same second do not collide', () async {
      final results = await Future.wait([
        auth.login(email: 'alice@example.com', password: _password),
        auth.login(email: 'alice@example.com', password: _password),
      ]);
      expect(results[0]['refresh_token'], isNot(results[1]['refresh_token']));
    });

    test('lockout after MAX_LOGIN_ATTEMPTS with generic message', () async {
      await registerUser('carol@example.com');
      for (var i = 0; i < 3; i++) {
        await expectLater(
          auth.login(email: 'carol@example.com', password: 'WrongPass1'),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'm',
              'Invalid email or password',
            ),
          ),
        );
      }
      // Correct password is refused while locked, with the same message.
      await expectLater(
        auth.login(email: 'carol@example.com', password: _password),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'm',
            'Invalid email or password',
          ),
        ),
      );
      final r = await db.query(
        "SELECT failed_login_attempts, locked_until IS NOT NULL FROM users WHERE email = 'carol@example.com'",
      );
      expect(r.first[0], 3);
      expect(r.first[1], isTrue);

      await expectLater(
        auth.login(email: 'nobody@example.com', password: _password),
        throwsA(isA<AuthException>()),
      );
    });

    test('refresh rotates; reuse revokes the whole family (committed)', () async {
      final login = await auth.login(
        email: 'alice@example.com',
        password: _password,
      );
      final r1 = login['refresh_token'] as String;

      final rotated = await auth.refreshToken(r1);
      final r2 = rotated['refresh_token'] as String;
      expect(r2, isNot(r1));

      // Reusing r1 is detected...
      await expectLater(
        auth.refreshToken(r1),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'm',
            'Token has been revoked',
          ),
        ),
      );
      // ...and the revocation of r2 was committed despite the error.
      await expectLater(auth.refreshToken(r2), throwsA(isA<AuthException>()));

      final uid = await userIdFor('alice@example.com');
      final active = await db.query(
        'SELECT count(*) FROM refresh_tokens WHERE user_id = @u AND revoked = false',
        parameters: {'u': uid},
      );
      expect(active.first[0], 0);
    });

    test('concurrent refresh with the same token: only one succeeds', () async {
      final login = await auth.login(
        email: 'alice@example.com',
        password: _password,
      );
      final token = login['refresh_token'] as String;
      final outcomes = await Future.wait([
        auth.refreshToken(token).then((_) => 'ok', onError: (_) => 'err'),
        auth.refreshToken(token).then((_) => 'ok', onError: (_) => 'err'),
      ]);
      expect(outcomes.where((o) => o == 'ok'), hasLength(1));
    });

    test('access token and garbage are not valid refresh tokens', () async {
      final login = await auth.login(
        email: 'alice@example.com',
        password: _password,
      );
      await expectLater(
        auth.refreshToken(login['access_token'] as String),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        auth.refreshToken('garbage'),
        throwsA(isA<AuthException>()),
      );
    });

    test('logout revokes the given token only for its owner', () async {
      final uid = await userIdFor('alice@example.com');
      final login = await auth.login(
        email: 'alice@example.com',
        password: _password,
      );
      final token = login['refresh_token'] as String;

      final otherId = await registerUser('dave@example.com');
      await auth.logout(otherId, refreshTokenValue: token);
      expect((await auth.refreshToken(token))['refresh_token'], isA<String>());

      final login2 = await auth.login(
        email: 'alice@example.com',
        password: _password,
      );
      await auth.logout(
        uid,
        refreshTokenValue: login2['refresh_token'] as String,
      );
      await expectLater(
        auth.refreshToken(login2['refresh_token'] as String),
        throwsA(isA<AuthException>()),
      );
    });
  }, skip: _skip);

  group('users', () {
    test('profile update and username conflict', () async {
      final uid = await userIdFor('alice@example.com');
      final repo = UsersRepository(db);
      final updated = await repo.updateProfile(uid, {'bio': 'Hi', 'age': 30});
      expect(updated?['bio'], 'Hi');
      expect(updated?['age'], 30);

      final daveId = await userIdFor('dave@example.com');
      await expectLater(
        repo.updateProfile(daveId, {'username': 'alice'}),
        throwsA(isA<ConflictException>()),
      );
    });
  }, skip: _skip);

  group('progress', () {
    test('weight log pagination is stable and non-overlapping', () async {
      final uid = await userIdFor('alice@example.com');
      final repo = ProgressRepository(db);
      for (var i = 1; i <= 5; i++) {
        await repo.logWeight(uid, 70.0 + i);
      }
      const p1 = Pagination(limit: 2, offset: 0);
      const p2 = Pagination(limit: 2, offset: 2);
      const p3 = Pagination(limit: 2, offset: 4);
      final page1 = await repo.getWeightLog(uid, p1);
      final page2 = await repo.getWeightLog(uid, p2);
      final page3 = await repo.getWeightLog(uid, p3);
      expect(page1, hasLength(3), reason: 'limit + 1 row signals has_more');
      expect(page2, hasLength(3));
      expect(page3, hasLength(1));
      final ids = [
        ...page1.take(2),
        ...page2.take(2),
        ...page3,
      ].map((e) => e['id']).toSet();
      expect(ids, hasLength(5));
    });

    test('goals: create, toggle, set explicitly, owner-only', () async {
      final uid = await userIdFor('alice@example.com');
      final daveId = await userIdFor('dave@example.com');
      final repo = ProgressRepository(db);
      final goal = await repo.createGoal(
        uid,
        title: 'Run 5k',
        targetValue: 5,
        deadline: DateTime.utc(2027),
      );
      expect(goal['is_completed'], isFalse);
      expect(goal['deadline'], '2027-01-01T00:00:00.000Z');
      final id = goal['id'] as String;

      expect((await repo.setGoalCompleted(uid, id))?['is_completed'], isTrue);
      expect((await repo.setGoalCompleted(uid, id))?['is_completed'], isFalse);
      expect(
        (await repo.setGoalCompleted(
          uid,
          id,
          completed: true,
        ))?['is_completed'],
        isTrue,
      );
      expect(
        (await repo.setGoalCompleted(
          uid,
          id,
          completed: true,
        ))?['is_completed'],
        isTrue,
      );
      expect(await repo.setGoalCompleted(daveId, id), isNull);
    });

    test('sessions: unknown workout_id -> BadRequestException', () async {
      final uid = await userIdFor('alice@example.com');
      final repo = ProgressRepository(db);
      await expectLater(
        repo.logWorkoutSession(
          uid,
          workoutName: 'Ghost',
          workoutId: '00000000-0000-4000-8000-000000000000',
        ),
        throwsA(isA<BadRequestException>()),
      );
      final workouts = await WorkoutsRepository(db).getWorkouts(
        pagination: const Pagination(limit: 1, offset: 0),
      );
      final ok = await repo.logWorkoutSession(
        uid,
        workoutName: 'Real',
        workoutId: workouts.first['id'] as String,
        durationMinutes: 30,
      );
      expect(ok['duration_minutes'], 30);
      final noWorkout = await repo.logWorkoutSession(uid, workoutName: 'Free');
      expect(noWorkout['workout_id'], isNull);
    });
  }, skip: _skip);

  group('nutrition & catalog', () {
    test('water defaults to 0 and upserts per day', () async {
      final uid = await userIdFor('dave@example.com');
      final repo = NutritionRepository(db);
      final empty = await repo.getTodayWater(uid);
      expect(empty['glasses'], 0);
      expect(empty.containsKey('id'), isFalse);
      expect(empty['date'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));

      await repo.updateWater(uid, 3);
      final updated = await repo.updateWater(uid, 5);
      expect(updated['glasses'], 5);
      expect((await repo.getTodayWater(uid))['glasses'], 5);
      final rows = await db.query(
        'SELECT count(*) FROM water_log WHERE user_id = @u',
        parameters: {'u': uid},
      );
      expect(rows.first[0], 1);
    });

    test('catalog lists honour limit/offset', () async {
      const one = Pagination(limit: 1, offset: 0);
      final workouts = await WorkoutsRepository(
        db,
      ).getWorkouts(pagination: one);
      expect(workouts.length, lessThanOrEqualTo(2));
      final recipes = await NutritionRepository(db).getRecipes(pagination: one);
      expect(recipes.length, lessThanOrEqualTo(2));
      final meals = await NutritionRepository(db).getMealPlans(pagination: one);
      expect(meals.length, lessThanOrEqualTo(2));
      final far = await QuotesRepository(db).getQuotes(
        pagination: const Pagination(limit: 10, offset: 100000),
      );
      expect(far, isEmpty);
    });
  }, skip: _skip);
}
