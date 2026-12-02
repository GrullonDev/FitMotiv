import 'package:dart_frog/dart_frog.dart';

import '../../../../../lib/core/database/database.dart';
import '../../../../../lib/core/middleware/auth_middleware.dart';
import '../../../../../lib/core/utils/json_response.dart';
import '../../../../../lib/core/utils/request_helpers.dart';
import '../../../../../lib/features/progress/data/progress_repository.dart';

Future<Response> onRequest(RequestContext context) async {
  final authUser = context.read<AuthUser>();
  final repo = ProgressRepository(context.read<Database>());

  switch (context.request.method) {
    case HttpMethod.get:
      final pagination = Pagination.fromQuery(
        context.request.uri.queryParameters,
      );
      final rows = await repo.getGoals(authUser.id, pagination);
      return jsonPaginated(rows, pagination);
    case HttpMethod.post:
      final body = await parseJsonBody(context);
      final goal = await repo.createGoal(
        authUser.id,
        title: readRequiredString(
          body,
          'title',
          label: 'Goal title',
          maxLength: 200,
        ),
        description: readString(body, 'description') ?? '',
        targetValue: readDouble(body, 'target_value') ?? 0,
        unit: readString(body, 'unit', maxLength: 50) ?? '',
        icon: readString(body, 'icon', maxLength: 50) ?? 'flag',
        deadline: readDateTime(body, 'deadline'),
      );
      return jsonCreated(goal);
    default:
      return methodNotAllowed();
  }
}
