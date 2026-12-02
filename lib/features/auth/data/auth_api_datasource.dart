import 'package:fit_motiv/core/network/api_client.dart';

/// HTTP calls for authentication. Throws `ApiException` on failure.
class AuthApiDatasource {
  AuthApiDatasource(this._client);

  final ApiClient _client;

  static const _auth = '/api/v1/auth';

  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _client.post(
      '$_auth/login',
      data: {'email': email, 'password': password},
    );
    return ApiClient.asMap(data);
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String fullName,
    required String username,
  }) async {
    final data = await _client.post(
      '$_auth/register',
      data: {
        'email': email,
        'password': password,
        'full_name': fullName,
        if (username.isNotEmpty) 'username': username,
      },
    );
    return ApiClient.asMap(data);
  }

  Future<void> logout(String? refreshToken) async {
    await _client.post(
      '$_auth/logout',
      data: {if (refreshToken != null) 'refresh_token': refreshToken},
    );
  }

  Future<Map<String, dynamic>> me() async {
    return ApiClient.asMap(await _client.get('/api/v1/users/me'));
  }
}
