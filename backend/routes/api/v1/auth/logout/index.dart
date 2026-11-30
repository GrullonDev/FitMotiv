import 'package:dart_frog/dart_frog.dart';

import '../../../../../lib/core/database/database.dart';
import '../../../../../lib/core/middleware/auth_middleware.dart';
import '../../../../../lib/core/utils/json_response.dart';
import '../../../../../lib/core/utils/request_helpers.dart';
import '../../../../../lib/features/auth/data/auth_repository.dart';

/// POST /api/v1/auth/logout — requires an access token (authMiddleware
/// rejects refresh tokens). Optional body: `{"refresh_token": "..."}`.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) return methodNotAllowed();

  final authUser = context.read<AuthUser>();
  final body = await parseJsonBody(context);
  final refreshToken = body['refresh_token'];
  // Absent/null -> revoke all sessions; a value must be a non-empty string
  // (an empty string must not silently mean "log out everywhere").
  if (refreshToken != null &&
      (refreshToken is! String || refreshToken.trim().isEmpty)) {
    throw BadRequestException(
      'refresh_token must be a non-empty string',
      field: 'refresh_token',
    );
  }

  await AuthRepository(context.read<Database>()).logout(
    authUser.id,
    refreshTokenValue: refreshToken as String?,
  );

  return jsonOk({'message': 'Logged out successfully'});
}
