import 'ist.dart';

abstract final class Fmt {
  static const dash = '—';

  static String mbps(double? v) => v == null ? dash : '${_num(v)} Mbps';
  static String ms(double? v) => v == null ? dash : '${v.round()} ms';
  static String percent(double? v) => v == null ? dash : '${_num(v, maxDecimals: 1)}%';
  static String score(int? v) => v == null ? '--' : '$v';

  static String _num(double v, {int maxDecimals = 1}) {
    if (v >= 100) return v.round().toString();
    final s = v.toStringAsFixed(maxDecimals);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  static String count(int n, String singular, [String? plural]) =>
      '$n ${n == 1 ? singular : (plural ?? '${singular}s')}';

  /// "just now", "5 min ago", "3 h ago", "2 days ago", then a date.
  static String relative(DateTime? moment, {DateTime? now}) {
    if (moment == null) return 'Never';
    final diff = (now ?? DateTime.now()).toUtc().difference(moment.toUtc());
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays < 30) return '${count(diff.inDays, 'day')} ago';
    return date(moment);
  }

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// Date in IST, e.g. "27 Nov 2026".
  static String date(DateTime moment) {
    final d = toIst(moment);
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  /// Date and time in IST, e.g. "27 Nov 2026, 4:05 pm IST".
  static String dateTime(DateTime moment) {
    final d = toIst(moment);
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '${date(moment)}, $h:$m ${d.hour < 12 ? 'am' : 'pm'} IST';
  }
}
