import 'package:fit_motiv/core/network/api_client.dart';

abstract class WaterRepository {
  /// Glasses of water logged today.
  Future<int> getTodayGlasses();

  /// Sets today's total and returns the stored value.
  Future<int> setTodayGlasses(int glasses);
}

/// `GET/PUT /api/v1/nutrition/water` (authenticated).
class WaterApiDatasource implements WaterRepository {
  WaterApiDatasource(this._client);

  final ApiClient _client;

  static const _path = '/api/v1/nutrition/water';

  @override
  Future<int> getTodayGlasses() async {
    return Json.integer(ApiClient.asMap(await _client.get(_path)), 'glasses');
  }

  @override
  Future<int> setTodayGlasses(int glasses) async {
    final data = await _client.put(_path, data: {'glasses': glasses});
    return Json.integer(ApiClient.asMap(data), 'glasses');
  }
}
