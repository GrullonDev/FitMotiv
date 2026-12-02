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
      final rows = await repo.getWeightLog(authUser.id, pagination);
      return jsonPaginated(rows, pagination);
    case HttpMethod.post:
      final body = await parseJsonBody(context);
      final weight = readDouble(body, 'weight');
      if (weight == null || weight <= 0 || weight > 1000) {
        throw BadRequestException(
          'Valid weight is required (0 < weight <= 1000)',
          field: 'weight',
        );
      }
      final entry = await repo.logWeight(
        authUser.id,
        weight,
        notes: readString(body, 'notes') ?? '',
      );
      return jsonCreated(entry);
    default:
      return methodNotAllowed();
  }
}
