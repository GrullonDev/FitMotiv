import 'package:dart_frog/dart_frog.dart';

import '../../../../lib/core/database/database.dart';
import '../../../../lib/core/middleware/auth_middleware.dart';
import '../../../../lib/core/utils/json_response.dart';
import '../../../../lib/core/utils/request_helpers.dart';
import '../../../../lib/features/progress/data/progress_repository.dart';

Future<Response> onRequest(RequestContext context) async {
  final authUser = context.read<AuthUser>();
  final repo = ProgressRepository(context.read<Database>());

  switch (context.request.method) {
    case HttpMethod.get:
      final pagination = Pagination.fromQuery(
        context.request.uri.queryParameters,
      );
      final rows = await repo.getWorkoutSessions(authUser.id, pagination);
      return jsonPaginated(rows, pagination);
    case HttpMethod.post:
      return _logSession(context, repo, authUser);
    default:
      return methodNotAllowed();
  }
}

Future<Response> _logSession(
  RequestContext context,
  ProgressRepository repo,
  AuthUser authUser,
) async {
  final body = await parseJsonBody(context);

  final workoutName = readRequiredString(
    body,
    'workout_name',
    label: 'Workout name',
    maxLength: 200,
  );
  final workoutId = readString(body, 'workout_id', maxLength: 36);
  if (workoutId != null && workoutId.isNotEmpty && !isValidUuid(workoutId)) {
    throw BadRequestException(
      'workout_id must be a UUID',
      field: 'workout_id',
    );
  }

  final session = await repo.logWorkoutSession(
    authUser.id,
    workoutName: workoutName,
    workoutId: (workoutId == null || workoutId.isEmpty) ? null : workoutId,
    durationMinutes:
        readInt(body, 'duration_minutes', min: 0, max: 24 * 60) ?? 0,
    caloriesBurned: readInt(body, 'calories_burned', min: 0, max: 100000) ?? 0,
    notes: readString(body, 'notes') ?? '',
  );
  return jsonCreated(session);
}
