import 'package:dart_frog/dart_frog.dart';

import '../../../../lib/core/database/database.dart';
import '../../../../lib/core/middleware/auth_middleware.dart';
import '../../../../lib/core/utils/json_response.dart';
import '../../../../lib/core/utils/request_helpers.dart';
import '../../../../lib/features/users/data/users_repository.dart';

Future<Response> onRequest(RequestContext context) async {
  final authUser = context.read<AuthUser>();
  final usersRepo = UsersRepository(context.read<Database>());

  switch (context.request.method) {
    case HttpMethod.get:
      final profile = await usersRepo.getProfile(authUser.id);
      if (profile == null) return jsonNotFound('Profile not found');
      return jsonOk(profile);
    case HttpMethod.patch:
      return _updateProfile(context, usersRepo, authUser);
    default:
      return methodNotAllowed();
  }
}

Future<Response> _updateProfile(
  RequestContext context,
  UsersRepository repo,
  AuthUser authUser,
) async {
  final body = await parseJsonBody(context);
  if (body.isEmpty) throw BadRequestException('Request body is empty');

  // Validate and type every accepted field; unknown keys are ignored.
  final fullName = readString(body, 'full_name', maxLength: 200);
  if (fullName != null && fullName.isEmpty) {
    throw BadRequestException('Full name cannot be empty', field: 'full_name');
  }
  final username = readString(body, 'username', maxLength: 50);
  if (username != null && username.isEmpty) {
    throw BadRequestException('Username cannot be empty', field: 'username');
  }

  final updates = <String, dynamic>{
    'full_name': fullName,
    'username': username,
    'bio': readString(body, 'bio'),
    'fitness_goal': readString(body, 'fitness_goal', maxLength: 200),
    'activity_level': readString(body, 'activity_level', maxLength: 200),
    'avatar_url': readString(body, 'avatar_url', maxLength: 2048),
    'age': readInt(body, 'age', min: 0, max: 150),
    'height': readDouble(body, 'height', min: 0, max: 400),
    'weight': readDouble(body, 'weight', min: 0, max: 1000),
  };

  final updated = await repo.updateProfile(authUser.id, updates);
  if (updated == null) return jsonNotFound('Profile not found');
  return jsonOk(updated);
}
