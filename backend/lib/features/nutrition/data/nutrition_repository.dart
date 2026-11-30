import '../../../core/database/database.dart';
import '../../../core/utils/request_helpers.dart' show Pagination;

class NutritionRepository {
  NutritionRepository(this._db);
  final Database _db;

  // --- Meal Plans ---

  Future<List<Map<String, dynamic>>> getMealPlans({
    required Pagination pagination,
  }) async {
    final result = await _db.query(
      '''
      SELECT id, title, description, calories, icon, badge_text,
             image_url, is_recommended, created_at
      FROM meal_plans
      WHERE is_public = true
      ORDER BY is_recommended DESC, created_at DESC, id DESC
      LIMIT @limit OFFSET @offset
      ''',
      parameters: {
        'limit': pagination.fetchLimit,
        'offset': pagination.offset,
      },
    );

    return result
        .map(
          (row) => {
            'id': row[0],
            'title': row[1],
            'description': row[2],
            'calories': row[3],
            'icon': row[4],
            'badge_text': row[5],
            'image_url': row[6],
            'is_recommended': row[7],
            'created_at': (row[8] as DateTime).toIso8601String(),
          },
        )
        .toList();
  }

  // --- Recipes ---

  Future<List<Map<String, dynamic>>> getRecipes({
    required Pagination pagination,
    String? category,
  }) async {
    final conditions = <String>['is_public = true'];
    final parameters = <String, dynamic>{};

    if (category != null && category.isNotEmpty) {
      conditions.add('category = @category');
      parameters['category'] = category;
    }

    final where = 'WHERE ${conditions.join(' AND ')}';
    parameters['limit'] = pagination.fetchLimit;
    parameters['offset'] = pagination.offset;

    final result = await _db.query(
      '''
      SELECT id, title, description, time, calories, category,
             image_url, rating, ingredients, instructions, created_at
      FROM recipes
      $where
      ORDER BY rating DESC, created_at DESC, id DESC
      LIMIT @limit OFFSET @offset
      ''',
      parameters: parameters,
    );

    return result.map(_recipeFromRow).toList();
  }

  Future<Map<String, dynamic>?> getRecipeById(String id) async {
    final result = await _db.query(
      '''
      SELECT id, title, description, time, calories, category,
             image_url, rating, ingredients, instructions, created_at
      FROM recipes
      WHERE id = @id AND is_public = true
      ''',
      parameters: {'id': id},
    );

    if (result.isEmpty) return null;
    return _recipeFromRow(result.first);
  }

  Future<Map<String, dynamic>?> getRandomRecipe() async {
    final result = await _db.query(
      '''
      SELECT id, title, description, time, calories, category,
             image_url, rating, ingredients, instructions, created_at
      FROM recipes
      WHERE is_public = true
      ORDER BY random()
      LIMIT 1
      ''',
    );

    if (result.isEmpty) return null;
    return _recipeFromRow(result.first);
  }

  // --- Water Log ---

  Future<Map<String, dynamic>> getTodayWater(String userId) async {
    // "Today" is the database's CURRENT_DATE, the same day updateWater uses.
    final result = await _db.query(
      '''
      SELECT w.id, COALESCE(w.glasses, 0), d.today
      FROM (SELECT CURRENT_DATE AS today) d
      LEFT JOIN water_log w ON w.user_id = @user_id AND w.date = d.today
      ''',
      parameters: {'user_id': userId},
    );

    final row = result.first;
    return {
      if (row[0] != null) 'id': row[0],
      'glasses': row[1],
      'date': (row[2] as DateTime).toIso8601String().split('T')[0],
    };
  }

  Future<Map<String, dynamic>> updateWater(
    String userId,
    int glasses,
  ) async {
    final result = await _db.query(
      '''
      INSERT INTO water_log (user_id, glasses, date)
      VALUES (@user_id, @glasses, CURRENT_DATE)
      ON CONFLICT (user_id, date) DO UPDATE SET glasses = @glasses
      RETURNING id, glasses, date
      ''',
      parameters: {
        'user_id': userId,
        'glasses': glasses,
      },
    );

    final row = result.first;
    return {
      'id': row[0],
      'glasses': row[1],
      'date': (row[2] as DateTime).toIso8601String().split('T')[0],
    };
  }

  Map<String, dynamic> _recipeFromRow(List<dynamic> row) {
    final ingredients = row[8];
    return {
      'id': row[0],
      'title': row[1],
      'description': row[2],
      'time': row[3],
      'calories': row[4],
      'category': row[5],
      'image_url': row[6],
      'rating': row[7],
      'ingredients': ingredients is List ? ingredients : <String>[],
      'instructions': row[9],
      'created_at': (row[10] as DateTime).toIso8601String(),
    };
  }
}
