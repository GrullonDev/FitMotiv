import 'package:dart_frog/dart_frog.dart';

import '../../../../lib/core/database/database.dart';
import '../../../../lib/core/utils/json_response.dart';
import '../../../../lib/core/utils/request_helpers.dart';
import '../../../../lib/features/auth/data/auth_repository.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) return methodNotAllowed();

  final body = await parseJsonBody(context);

  final email = readString(body, 'email', maxLength: 254);
  final emailError = validateEmail(email);
  if (emailError != null) {
    throw BadRequestException(emailError, field: 'email');
  }

  // Passwords are not sanitized (any character is allowed), only typed.
  final password = body['password'];
  if (password != null && password is! String) {
    throw BadRequestException('password must be a string', field: 'password');
  }
  final passwordError = validatePassword(password as String?);
  if (passwordError != null) {
    throw BadRequestException(passwordError, field: 'password');
  }

  final fullName = readRequiredString(
    body,
    'full_name',
    label: 'Full name',
    maxLength: 200,
  );

  // Registration always returns 201 with a generic message (anti-enumeration);
  // a username conflict surfaces as 409 via ConflictException.
  final result = await AuthRepository(context.read<Database>()).register(
    email: email!,
    password: password!,
    fullName: fullName,
    username: readString(body, 'username', maxLength: 50) ?? '',
    bio: readString(body, 'bio') ?? '',
    fitnessGoal: readString(body, 'fitness_goal', maxLength: 200) ?? '',
    activityLevel: readString(body, 'activity_level', maxLength: 200) ?? '',
    age: readInt(body, 'age', min: 0, max: 150) ?? 0,
    height: readDouble(body, 'height', min: 0, max: 400) ?? 0.0,
    weight: readDouble(body, 'weight', min: 0, max: 1000) ?? 0.0,
  );
  return jsonCreated(result);
}
