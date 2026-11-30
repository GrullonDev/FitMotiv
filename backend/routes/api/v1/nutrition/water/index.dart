import 'package:dart_frog/dart_frog.dart';

import '../../../../../lib/core/database/database.dart';
import '../../../../../lib/core/middleware/auth_middleware.dart';
import '../../../../../lib/core/utils/json_response.dart';
import '../../../../../lib/core/utils/request_helpers.dart';
import '../../../../../lib/features/nutrition/data/nutrition_repository.dart';

/// GET/PUT /api/v1/nutrition/water — today's water intake (auth required).
Future<Response> onRequest(RequestContext context) async {
  final authUser = context.read<AuthUser>();
  final repo = NutritionRepository(context.read<Database>());

  switch (context.request.method) {
    case HttpMethod.get:
      return jsonOk(await repo.getTodayWater(authUser.id));
    case HttpMethod.put:
      final body = await parseJsonBody(context);
      final glasses = readInt(body, 'glasses', min: 0, max: 100);
      if (glasses == null) {
        throw BadRequestException(
          'Valid glasses count is required',
          field: 'glasses',
        );
      }
      return jsonOk(await repo.updateWater(authUser.id, glasses));
    default:
      return methodNotAllowed();
  }
}
