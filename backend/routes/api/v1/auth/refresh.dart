import 'package:dart_frog/dart_frog.dart';

import '../../../../lib/core/database/database.dart';
import '../../../../lib/core/utils/json_response.dart';
import '../../../../lib/core/utils/request_helpers.dart';
import '../../../../lib/features/auth/data/auth_repository.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) return methodNotAllowed();

  final body = await parseJsonBody(context);
  final refreshToken = body['refresh_token'];
  if (refreshToken is! String || refreshToken.isEmpty) {
    throw BadRequestException(
      'Refresh token is required',
      field: 'refresh_token',
    );
  }

  try {
    final result = await AuthRepository(
      context.read<Database>(),
    ).refreshToken(refreshToken);
    return jsonOk(result);
  } on AuthException catch (e) {
    return jsonUnauthorized(e.message);
  }
}
