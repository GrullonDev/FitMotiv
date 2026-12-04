// Daily quote catalog and selection: stable ids, both languages, one quote
// per local calendar day, no immediate repeats, midnight rollover.
import 'dart:async';

import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/dashboard/domain/daily_quotes.dart';
import 'package:fit_motiv/features/dashboard/presentation/dashboard_provider.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:flutter_test/flutter_test.dart';

class _PendingWorkouts implements WorkoutRepository {
  final daily = Completer<Workout?>();

  @override
  Future<Workout?> getWorkoutOfTheDay() => daily.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const catalog = DailyQuotes.catalog;

  group('catalog', () {
    test('stable unique ids with reviewed English and Spanish text', () {
      expect(catalog.length, greaterThanOrEqualTo(30));
      final ids = catalog.map((q) => q.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      for (final (i, q) in catalog.indexed) {
        // Ids are appended in order and never reused.
        expect(q.id, 'q${(i + 1).toString().padLeft(2, '0')}');
        expect(q.en.trim(), isNotEmpty, reason: q.id);
        expect(q.es.trim(), isNotEmpty, reason: q.id);
        expect(q.es, isNot(q.en), reason: q.id);
        // Short enough for the compact Home card.
        expect(q.en.length, lessThanOrEqualTo(90), reason: q.id);
        expect(q.es.length, lessThanOrEqualTo(90), reason: q.id);
      }
    });

    test('textFor picks the language and falls back to English', () {
      const q = DailyQuote(id: 'x', en: 'Go', es: 'Vamos');
      expect(q.textFor('es'), 'Vamos');
      expect(q.textFor('en'), 'Go');
      expect(q.textFor('fr'), 'Go');
      expect(const DailyQuote(id: 'y', en: 'Go', es: '').textFor('es'), 'Go');
    });
  });

  group('selection by local calendar date', () {
    test('same quote all day; a different one after local midnight', () {
      final morning = DailyQuotes.forDate(DateTime(2026, 12, 2, 0, 0, 0));
      expect(DailyQuotes.forDate(DateTime(2026, 12, 2, 12)), morning);
      expect(
        DailyQuotes.forDate(DateTime(2026, 12, 2, 23, 59, 59, 999)),
        morning,
      );
      final next = DailyQuotes.forDate(DateTime(2026, 12, 3));
      expect(next.id, isNot(morning.id));
    });

    test('no immediate repeats over years, across DST and year ends', () {
      var previous = DailyQuotes.forDate(DateTime(2025, 12, 1));
      for (var i = 1; i < 1000; i++) {
        // Noon avoids DST gaps; dates are local calendar dates.
        final day = DailyQuotes.forDate(DateTime(2025, 12, 1 + i, 12));
        expect(day.id, isNot(previous.id), reason: 'day $i');
        previous = day;
      }
    });

    test('every quote is shown once per cycle', () {
      final seen = {
        for (var i = 0; i < catalog.length; i++)
          DailyQuotes.forDate(DateTime(2026, 3, 1 + i)).id,
      };
      expect(seen, hasLength(catalog.length));
    });

    test('a one-quote catalog keeps showing it', () {
      const only = [DailyQuote(id: 'a', en: 'A', es: 'A')];
      expect(DailyQuotes.forDate(DateTime(2026, 1, 1), only).id, 'a');
      expect(DailyQuotes.forDate(DateTime(2026, 1, 2), only).id, 'a');
    });

    test('day number ignores time of day', () {
      expect(DailyQuotes.dayNumber(DateTime(2024)), 0);
      expect(DailyQuotes.dayNumber(DateTime(2024, 1, 2, 23, 59)), 1);
      expect(DailyQuotes.dayNumber(DateTime(2023, 12, 31, 12)), -1);
    });
  });

  group('DashboardProvider quote', () {
    test('available at once, even while the API is unreachable', () async {
      var now = DateTime(2026, 12, 2, 8);
      final workouts = _PendingWorkouts();
      final p = DashboardProvider(
        quotes: BundledQuoteRepository(clock: () => now),
        workouts: workouts,
      );
      unawaited(p.load());
      // The workout request is still pending (backend waking up).
      expect(p.quote, DailyQuotes.forDate(now));
      workouts.daily.complete(null);
    });

    test(
      'stable on reload the same day; changes on resume after midnight',
      () async {
        var now = DateTime(2026, 12, 2, 8);
        final workouts = _PendingWorkouts()..daily.complete(null);
        final p = DashboardProvider(
          quotes: BundledQuoteRepository(clock: () => now),
          workouts: workouts,
        );
        var notified = 0;
        p.addListener(() => notified++);

        // Nothing to refresh before the first load.
        p.refreshQuoteForToday();
        expect(p.quote, isNull);

        await p.load();
        final first = p.quote!;
        now = DateTime(2026, 12, 2, 23, 59, 59);
        await p.load();
        expect(p.quote!.id, first.id);

        notified = 0;
        p.refreshQuoteForToday();
        expect(p.quote!.id, first.id);
        expect(notified, 0);

        now = DateTime(2026, 12, 3, 0, 0, 5);
        p.refreshQuoteForToday();
        expect(p.quote!.id, isNot(first.id));
        expect(p.quote, DailyQuotes.forDate(now));
        expect(notified, 1);
      },
    );
  });
}
