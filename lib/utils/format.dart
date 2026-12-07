const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseIsoDate(String s) {
  final p = s.substring(0, 10).split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String fmtDate(DateTime d) => '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';

/// Adds calendar months and keeps the day-of-month where possible (31 Jan + 1 month = 28/29 Feb).
DateTime addMonths(DateTime d, int months) {
  final total = d.year * 12 + (d.month - 1) + months;
  final y = total ~/ 12;
  final m = total % 12 + 1;
  final lastDay = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, d.day > lastDay ? lastDay : d.day);
}

int daysBetween(DateTime from, DateTime to) => DateTime.utc(to.year, to.month, to.day)
    .difference(DateTime.utc(from.year, from.month, from.day))
    .inDays;

String dueLabel(DateTime due, DateTime today) {
  final n = daysBetween(today, due);
  if (n == 0) return 'Due today';
  if (n == 1) return 'Due tomorrow';
  if (n > 1) return 'Due in $n days';
  final days = -n;
  final unit = days == 1 ? 'day' : 'days';
  return 'Overdue by $days $unit';
}

String plainNumber(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

String fmtMoney(double v, String symbol) {
  final whole = v == v.roundToDouble();
  final parts = v.abs().toStringAsFixed(whole ? 0 : 2).split('.');
  final grouped = _group(parts[0], indian: symbol == '₹');
  final sign = v < 0 ? '-' : '';
  final decimals = parts.length > 1 ? '.${parts[1]}' : '';
  return '$sign$symbol$grouped$decimals';
}

String _group(String digits, {required bool indian}) {
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final size = indian ? 2 : 3;
  final chunks = <String>[];
  while (rest.length > size) {
    chunks.insert(0, rest.substring(rest.length - size));
    rest = rest.substring(0, rest.length - size);
  }
  if (rest.isNotEmpty) chunks.insert(0, rest);
  return '${chunks.join(',')},$last3';
}
