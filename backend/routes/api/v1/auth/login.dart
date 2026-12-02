import 'package:dart_frog/dart_frog.dart';

import '../../../../lib/core/database/database.dart';
import '../../../../lib/core/utils/json_response.dart';
import '../../../../lib/core/utils/request_helpers.dart';
import '../../../../lib/features/auth/data/auth_repository.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) return methodNotAllowed();

  final body = await parseJsonBody(context);
  final email = readString(body, 'email', maxLength: 254);
  final password = body['password'];

  if (email == null || email.isEmpty) {
    throw BadRequestException('Email is required', field: 'email');
  }
  if (password is! String || password.isEmpty) {
    throw BadRequestException('Password is required', field: 'password');
  }

  try {
    final result = await AuthRepository(context.read<Database>()).login(
      email: email,
      password: password,
    );
    return jsonOk(result);
  } on AuthException catch (e) {
    return jsonUnauthorized(e.message);
  }
}
