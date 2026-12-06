/// `9:41 AM`
String clockLabel(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Chat-list stamp: `9:41 AM` / `Yesterday` / `Sat` / `Dec 1`.
String listStamp(DateTime t, [DateTime? now]) {
  final n = now ?? DateTime.now();
  if (_sameDay(t, n)) return clockLabel(t);
  if (_sameDay(t, n.subtract(const Duration(days: 1)))) return 'Yesterday';
  if (n.difference(t).inDays < 7) return _weekdays[t.weekday - 1];
  return '${_months[t.month - 1]} ${t.day}';
}

/// Day separator inside a conversation: `Today` / `Yesterday` / `Dec 1, 2026`.
String dayLabel(DateTime t, [DateTime? now]) {
  final n = now ?? DateTime.now();
  if (_sameDay(t, n)) return 'Today';
  if (_sameDay(t, n.subtract(const Duration(days: 1)))) return 'Yesterday';
  return '${_months[t.month - 1]} ${t.day}, ${t.year}';
}

bool sameDay(DateTime a, DateTime b) => _sameDay(a, b);
