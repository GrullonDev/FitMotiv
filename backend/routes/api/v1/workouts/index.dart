import 'package:dart_frog/dart_frog.dart';

import '../../../../lib/core/database/database.dart';
import '../../../../lib/core/utils/json_response.dart';
import '../../../../lib/core/utils/request_helpers.dart';
import '../../../../lib/features/workouts/data/workouts_repository.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) return methodNotAllowed();

  final params = context.request.uri.queryParameters;
  final pagination = Pagination.fromQuery(params);
  final rows = await WorkoutsRepository(context.read<Database>()).getWorkouts(
    pagination: pagination,
    category: readQueryString(params, 'category'),
  );
  return jsonPaginated(rows, pagination);
}
