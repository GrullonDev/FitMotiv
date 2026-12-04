import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/progress/domain/weekly_activity.dart';
import 'package:flutter_test/flutter_test.dart';

WorkoutSession s(DateTime at, {int minutes = 20}) => WorkoutSession(
  id: '${at.microsecondsSinceEpoch}',
  workoutName: 'W',
  durationMinutes: minutes,
  completedAt: at,
);

void main() {
  // Wednesday 2026-12-02, 10:00 local.
  final now = DateTime(2026, 12, 2, 10);

  test('Monday-first week contains now and counts only that week', () {
    final week = WeeklyActivity.from([
      s(DateTime(2026, 11, 30, 7)), // Mon, in week
      s(DateTime(2026, 11, 30, 19), minutes: 10), // same day, in week
      s(DateTime(2026, 12, 6, 23, 59)), // Sun, last day in week
      s(DateTime(2026, 11, 29, 23, 59)), // previous Sunday, out
      s(DateTime(2026, 12, 7)), // next Monday, out
      const WorkoutSession(id: 'x', workoutName: 'no date'),
    ], now: now);
    expect(week.days.first, DateTime(2026, 11, 30));
    expect(week.days.last, DateTime(2026, 12, 6));
    expect(week.sessions, 3);
    expect(week.minutes, 50);
    expect(week.activeDays, {DateTime(2026, 11, 30), DateTime(2026, 12, 6)});
    expect(week.isActive(DateTime(2026, 12, 1)), isFalse);
  });

  test('Sunday-first week (firstDayOfWeekIndex 0)', () {
    final week = WeeklyActivity.from(
      [s(DateTime(2026, 11, 29, 8)), s(DateTime(2026, 12, 6, 8))],
      now: now,
      firstDayOfWeekIndex: 0,
    );
    expect(week.days.first, DateTime(2026, 11, 29));
    expect(week.days.last, DateTime(2026, 12, 5));
    expect(week.sessions, 1);
  });

  test('today is the first day of the week', () {
    final monday = DateTime(2026, 11, 30, 0, 1);
    final week = WeeklyActivity.from(const [], now: monday);
    expect(week.days.first, DateTime(2026, 11, 30));
    expect(week.sessions, 0);
    expect(week.activeDays, isEmpty);
  });

  test('today is the last day (Sunday, Monday-first)', () {
    final sunday = DateTime(2026, 12, 6, 22);
    final week = WeeklyActivity.from(const [], now: sunday);
    expect(week.days.first, DateTime(2026, 11, 30));
    expect(week.days.last, DateTime(2026, 12, 6));
  });
}
