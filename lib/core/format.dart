import 'package:intl/intl.dart';

final NumberFormat _whole = NumberFormat('#,##0', 'en_US');
final NumberFormat _cents = NumberFormat('#,##0.00', 'en_US');

String currencySymbol(String currency) => currency.toUpperCase() == 'BDT' ? 'Tk' : currency.toUpperCase();

/// "Tk 1,250" or "Tk 12.50".
String formatMoney(String currency, num amount) {
  final isWhole = amount == amount.roundToDouble();
  return '${currencySymbol(currency)} ${(isWhole ? _whole : _cents).format(amount)}';
}

/// "Tk 40 - 50", "Tk 40", or "Price on request".
String formatPriceRange(String currency, double? min, double? max) {
  if (min == null) return 'Price on request';
  if (max == null || max == min) return formatMoney(currency, min);
  // Both ends use the same style: "Tk 10.00 - 12.50", not "Tk 10 - 12.50".
  final whole = min == min.roundToDouble() && max == max.roundToDouble();
  final f = whole ? _whole : _cents;
  return '${currencySymbol(currency)} ${f.format(min)} - ${f.format(max)}';
}

/// Short unit: "Pieces [pcs]" -> "pcs"; anything else as is; null -> "units".
String shortUnit(String? unit) {
  if (unit == null || unit.trim().isEmpty) return 'units';
  final match = RegExp(r'\[([^\]]+)\]').firstMatch(unit);
  return (match?.group(1) ?? unit).trim();
}

/// "100 pcs".
String formatQuantity(int qty, String? unit) => '${_whole.format(qty)} ${shortUnit(unit)}';

/// "just now", "5m", "3h", "2d", or "12 Nov" / "12 Nov 2025" for older dates.
String timeAgo(DateTime? t, {DateTime? now}) {
  if (t == null) return '';
  final n = now ?? DateTime.now();
  final d = n.difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes}m';
  if (d.inDays < 1) return '${d.inHours}h';
  if (d.inDays < 7) return '${d.inDays}d';
  return DateFormat(t.year == n.year ? 'd MMM' : 'd MMM yyyy').format(t);
}
