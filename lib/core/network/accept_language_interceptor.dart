import 'package:dio/dio.dart';

/// Sends the app's resolved language (`es` or `en`) as `Accept-Language`,
/// read per request so a language change applies to the next call.
class AcceptLanguageInterceptor extends Interceptor {
  AcceptLanguageInterceptor(this._languageTag);

  final String Function() _languageTag;

  static const header = 'Accept-Language';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers[header] = _languageTag();
    handler.next(options);
  }
}
