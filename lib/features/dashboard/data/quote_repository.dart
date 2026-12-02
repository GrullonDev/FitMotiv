import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/core/network/api_exception.dart';

class Quote {
  const Quote(this.text, {this.author = '', this.isFallback = false});

  final String text;
  final String author;

  /// True when the quote comes from the bundled list (API unavailable).
  final bool isFallback;
}

abstract class QuoteRepository {
  Future<Quote> getDailyQuote();
}

/// Fetches `GET /api/v1/quotes/random`. Quotes are decorative, so on API
/// failure a bundled quote is returned and flagged with [Quote.isFallback]
/// (documented behaviour since "Phase 7: dashboard quotes with local
/// fallback"). All other features propagate errors.
class QuoteApiRepository implements QuoteRepository {
  QuoteApiRepository(this._client, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ApiClient _client;
  final DateTime Function() _clock;

  static const fallbackQuotes = [
    "The only bad workout is the one that didn't happen.",
    "Your body can do it. It's your mind you need to convince.",
    'Every workout is progress, no matter how small.',
    'Take care of your body. It is the only place you have to live.',
    'Your only limit is you.',
  ];

  @override
  Future<Quote> getDailyQuote() async {
    try {
      final data = ApiClient.asMap(await _client.get('/api/v1/quotes/random'));
      final text = Json.string(data, 'text');
      if (text.isNotEmpty) {
        return Quote(text, author: Json.string(data, 'author'));
      }
    } on ApiException {
      // Fall through to the bundled quote.
    }
    final now = _clock();
    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    return Quote(
      fallbackQuotes[dayOfYear % fallbackQuotes.length],
      isFallback: true,
    );
  }
}
