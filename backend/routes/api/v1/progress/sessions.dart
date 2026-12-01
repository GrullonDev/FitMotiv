import 'package:backend/core/database/database.dart';
import 'package:backend/core/middleware/auth_middleware.dart';
import 'package:backend/core/utils/json_response.dart';
import 'package:backend/core/utils/request_helpers.dart';
import 'package:backend/features/progress/data/progress_repository.dart';
import 'package:dart_frog/dart_frog.dart';

Future<Response> onRequest(RequestContext context) async {
  final authUser = context.read<AuthUser>();
  final db = context.read<Database>();
  final repo = ProgressRepository(db);

  switch (context.request.method) {
    case HttpMethod.get:
      final params = context.request.uri.queryParameters;
      final limit = parsePaginationParam(params['limit'], defaultValue: 50, max: 100);
      final offset = parsePaginationParam(params['offset']);
      final sessions = await repo.getWorkoutSessions(authUser.id, limit: limit, offset: offset);
      return jsonOk(sessions);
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

  final workoutName = body['workout_name'] as String?;
  if (workoutName == null || workoutName.isEmpty) {
    return jsonError('Workout name is required');
  }

  final session = await repo.logWorkoutSession(authUser.id, body);
  return jsonCreated(session);
}
