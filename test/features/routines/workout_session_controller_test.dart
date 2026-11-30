import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

const _workout = Workout(
  id: 'w1',
  name: 'Quick',
  exercises: [
    Exercise(id: 'e1', name: 'Plank', seconds: 3, restSeconds: 2),
    Exercise(id: 'e2', name: 'Squats', reps: 10),
  ],
);

void main() {
  testWidgets('runs timers, rests, completes and logs the session', (
    tester,
  ) async {
    final progress = FakeProgressRepository();
    final controller = WorkoutSessionController(
      workout: _workout,
      progress: progress,
    )..start();
    addTearDown(controller.dispose);

    expect(controller.current.name, 'Plank');
    expect(controller.remainingSeconds, 3);

    await tester.pump(const Duration(seconds: 3));
    expect(controller.phase, WorkoutPhase.rest);
    expect(controller.remainingSeconds, 2);

    controller.togglePause();
    await tester.pump(const Duration(seconds: 5));
    expect(controller.remainingSeconds, 2, reason: 'paused');
    controller.togglePause();

    await tester.pump(const Duration(seconds: 2));
    expect(controller.phase, WorkoutPhase.exercise);
    expect(controller.current.name, 'Squats');

    controller.advance(); // reps-based exercise finished by the user
    await tester.pump();
    expect(controller.phase, WorkoutPhase.completed);
    expect(controller.saveState, SaveState.saved);
    expect(progress.loggedSessions, ['w1|Quick|1']);
  });

  testWidgets('a failed save is reported and can be retried', (tester) async {
    final progress = FakeProgressRepository()
      ..error = const ApiException(ApiErrorKind.network);
    final controller = WorkoutSessionController(
      workout: _workout,
      progress: progress,
    )..start();
    addTearDown(controller.dispose);

    controller
      ..advance()
      ..advance()
      ..advance();
    await tester.pump();
    expect(controller.saveState, SaveState.failed);
    expect(controller.saveError?.kind, ApiErrorKind.network);

    progress.error = null;
    await controller.saveSession();
    expect(controller.saveState, SaveState.saved);
  });

  testWidgets('rest_seconds 0 skips the rest phase', (tester) async {
    final controller = WorkoutSessionController(
      workout: const Workout(
        id: 'w2',
        name: 'No rest',
        exercises: [
          Exercise(id: 'a', name: 'Push-ups', reps: 10, restSeconds: 0),
          Exercise(id: 'b', name: 'Wall sit', seconds: 20),
        ],
      ),
      progress: FakeProgressRepository(),
    )..start();
    addTearDown(controller.dispose);

    controller.advance();
    expect(controller.phase, WorkoutPhase.exercise);
    expect(controller.current.name, 'Wall sit');
    expect(controller.remainingSeconds, 20);
  });
}
