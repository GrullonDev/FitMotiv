import 'package:fit_motiv/features/dashboard/domain/daily_quotes.dart';

/// Source of the dashboard's daily quote.
abstract class QuoteRepository {
  /// The quote for the device's current local calendar day.
  DailyQuote today();
}

/// Picks today's quote from the bundled bilingual catalog by local date, so
/// it is available offline and while the backend is waking up, and stays the
/// same for the whole day. (The app no longer calls `GET /api/v1/quotes/
/// random`: it returns a random English quote per request, which cannot be
/// stable for a day or follow the app language. The endpoint is unchanged
/// for older builds.)
class BundledQuoteRepository implements QuoteRepository {
  BundledQuoteRepository({
    DateTime Function()? clock,
    List<DailyQuote> quotes = DailyQuotes.catalog,
  }) : _clock = clock ?? DateTime.now,
       _quotes = quotes;

  final DateTime Function() _clock;
  final List<DailyQuote> _quotes;

  @override
  DailyQuote today() => DailyQuotes.forDate(_clock().toLocal(), _quotes);
}
