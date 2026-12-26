String dayKey(DateTime time) {
  final local = time.toLocal();
  return '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}

DateTime localDay(DateTime time) {
  final l = time.toLocal();
  return DateTime(l.year, l.month, l.day);
}

int calcStreak(Set<String> signedDays, DateTime now) {
  var cursor = localDay(now);
  if (!signedDays.contains(dayKey(cursor))) {
    // Before today's sign-in, show the still-alive streak ending yesterday.
    cursor = cursor.subtract(const Duration(days: 1));
    if (!signedDays.contains(dayKey(cursor))) return 0;
  }
  var streak = 0;
  while (signedDays.contains(dayKey(cursor))) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

String formatClock(int ms) {
  final totalSeconds = ms ~/ 1000;
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
