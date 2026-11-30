import 'package:dart_frog/dart_frog.dart';

import '../../../../../lib/core/database/database.dart';
import '../../../../../lib/core/middleware/auth_middleware.dart';
import '../../../../../lib/core/utils/json_response.dart';
import '../../../../../lib/core/utils/request_helpers.dart';
import '../../../../../lib/features/progress/data/progress_repository.dart';

/// PATCH /api/v1/progress/goals/{id}
/// Empty body toggles `is_completed`; `{"is_completed": bool}` sets it.
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.patch) return methodNotAllowed();
  if (!isValidUuid(id)) return jsonNotFound('Goal not found');

  final authUser = context.read<AuthUser>();
  final body = await parseJsonBody(context);
  final completed = readBool(body, 'is_completed');

  final goal = await ProgressRepository(
    context.read<Database>(),
  ).setGoalCompleted(authUser.id, id, completed: completed);
  if (goal == null) return jsonNotFound('Goal not found');
  return jsonOk(goal);
}
