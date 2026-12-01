import 'package:intl/intl.dart';

final NumberFormat _grouped = NumberFormat('#,##0');
final NumberFormat _one = NumberFormat('#,##0.0');
final NumberFormat _two = NumberFormat('#,##0.00');
final NumberFormat _three = NumberFormat('#,##0.000');

/// Formats a number for display. Returns an em dash for null/NaN/infinite.
String n(num? value, {int decimals = 2}) {
  if (value == null || value.isNaN || value.isInfinite) return '—';
  final v = value.toDouble();
  if (decimals <= 0) return _grouped.format(v);
  if (decimals == 1) return _one.format(v);
  if (decimals == 2) return _two.format(v);
  if (decimals == 3) return _three.format(v);
  return NumberFormat('#,##0.${'0' * decimals}').format(v);
}

/// Compact form without forced trailing zeros (useful for ratios).
String nCompact(num? value, {int maxDecimals = 3}) {
  if (value == null || value.isNaN || value.isInfinite) return '—';
  var text = value.toDouble().toStringAsFixed(maxDecimals);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '');
    text = text.replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}

String kg(num? value, {int decimals = 1}) => '${n(value, decimals: decimals)} kg';

String mpa(num? value, {int decimals = 1}) =>
    '${n(value, decimals: decimals)} N/mm²';

String percent(num? value, {int decimals = 1}) =>
    '${n(value, decimals: decimals)}%';

String fmtDate(DateTime date) => DateFormat('d MMM yyyy').format(date);

String fmtDateShort(DateTime date) => DateFormat('d MMM').format(date);

String fmtDateTime(DateTime date) =>
    DateFormat('d MMM yyyy · h:mm a').format(date);

String fmtTime(DateTime date) => DateFormat('h:mm a').format(date);

String fileSafe(String value) {
  final cleaned = value
      .trim()
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return cleaned.isEmpty ? 'mix_design' : cleaned;
}

String plural(int count, String singular, [String? plural]) =>
    count == 1 ? singular : (plural ?? '${singular}s');

String initials(String value) {
  final parts = value.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return 'CL';
  if (parts.length == 1) {
    return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts.first[0] + parts.last[0]).toUpperCase();
}
