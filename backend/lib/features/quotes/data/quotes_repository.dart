import '../../../core/database/database.dart';
import '../../../core/utils/request_helpers.dart' show Pagination;

class QuotesRepository {
  QuotesRepository(this._db);
  final Database _db;

  Future<Map<String, dynamic>?> getRandomQuote() async {
    final result = await _db.query(
      '''
      SELECT id, text, author, category
      FROM quotes
      ORDER BY random()
      LIMIT 1
      ''',
    );

    if (result.isEmpty) return null;

    final row = result.first;
    return {
      'id': row[0],
      'text': row[1],
      'author': row[2],
      'category': row[3],
    };
  }

  /// Stable order (newest first) so that pages do not overlap; use
  /// [getRandomQuote] for a random quote.
  Future<List<Map<String, dynamic>>> getQuotes({
    required Pagination pagination,
    String? category,
  }) async {
    final conditions = <String>[];
    final parameters = <String, dynamic>{};

    if (category != null && category.isNotEmpty) {
      conditions.add('category = @category');
      parameters['category'] = category;
    }

    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    parameters['limit'] = pagination.fetchLimit;
    parameters['offset'] = pagination.offset;

    final result = await _db.query(
      '''
      SELECT id, text, author, category
      FROM quotes
      $where
      ORDER BY created_at DESC, id DESC
      LIMIT @limit OFFSET @offset
      ''',
      parameters: parameters,
    );

    return result
        .map(
          (row) => {
            'id': row[0],
            'text': row[1],
            'author': row[2],
            'category': row[3],
          },
        )
        .toList();
  }
}
