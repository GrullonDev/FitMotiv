import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';

/// Localized, user-facing text for an error raised by the data layer.
///
/// Validation/conflict errors show the server's message (it explains which
/// field is wrong); every other category uses a localized generic message so
/// internal details never reach the UI.
String errorText(AppLocalizations l10n, Object? error) {
  if (error is! ApiException) return l10n.errorGeneric;
  switch (error.kind) {
    case ApiErrorKind.network:
      return l10n.errorNetwork;
    case ApiErrorKind.timeout:
      return l10n.errorTimeout;
    case ApiErrorKind.rateLimited:
      return l10n.errorRateLimited;
    case ApiErrorKind.server:
      return l10n.errorServer;
    case ApiErrorKind.unauthorized:
    case ApiErrorKind.forbidden:
      return l10n.errorUnauthorized;
    case ApiErrorKind.notConfigured:
      return l10n.errorNotConfigured;
    case ApiErrorKind.validation:
    case ApiErrorKind.conflict:
      final message = error.message;
      return message != null && message.isNotEmpty
          ? message
          : l10n.errorGeneric;
    case ApiErrorKind.notFound:
    case ApiErrorKind.invalidResponse:
    case ApiErrorKind.unknown:
      return l10n.errorGeneric;
  }
}
