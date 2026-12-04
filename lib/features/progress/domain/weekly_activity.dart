import 'package:fit_motiv/features/progress/domain/progress_models.dart';

/// Activity in the current calendar week, derived from logged sessions.
class WeeklyActivity {
  const WeeklyActivity({
    required this.days,
    required this.activeDays,
    required this.sessions,
    required this.minutes,
  });

  /// Builds the week containing [now] that starts on [firstDayOfWeekIndex]
  /// (0 = Sunday … 6 = Saturday, as in `MaterialLocalizations`).
  /// Dates are compared in local time.
  factory WeeklyActivity.from(
    List<WorkoutSession> sessions, {
    required DateTime now,
    int firstDayOfWeekIndex = 1,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    // DateTime.weekday: Monday = 1 … Sunday = 7; convert to 0 = Sunday.
    final offset = (today.weekday % 7 - firstDayOfWeekIndex) % 7;
    final start = DateTime(today.year, today.month, today.day - offset);
    final days = [
      for (var i = 0; i < 7; i++)
        DateTime(start.year, start.month, start.day + i),
    ];
    final end = DateTime(start.year, start.month, start.day + 7);

    final active = <DateTime>{};
    var count = 0;
    var minutes = 0;
    for (final session in sessions) {
      final at = session.completedAt;
      if (at == null || at.isBefore(start) || !at.isBefore(end)) continue;
      count++;
      minutes += session.durationMinutes;
      active.add(DateTime(at.year, at.month, at.day));
    }
    return WeeklyActivity(
      days: days,
      activeDays: active,
      sessions: count,
      minutes: minutes,
    );
  }

  /// The seven local dates of the week, in display order.
  final List<DateTime> days;

  /// Dates (at local midnight) with at least one session.
  final Set<DateTime> activeDays;
  final int sessions;
  final int minutes;

  bool isActive(DateTime day) => activeDays.contains(day);
}
