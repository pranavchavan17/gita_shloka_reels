class AppDateUtils {
  AppDateUtils._();

  /// Returns local calendar date formatted as `YYYY-MM-DD`.
  static String todayKey([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns yesterday's local calendar date formatted as `YYYY-MM-DD`.
  static String yesterdayKey([DateTime? now]) {
    final dt = (now ?? DateTime.now()).subtract(const Duration(days: 1));
    return todayKey(dt);
  }

  /// Formats a Duration as `MM:SS`.
  static String formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 359999);
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
