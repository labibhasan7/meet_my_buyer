import 'package:intl/intl.dart';

final NumberFormat _whole = NumberFormat('#,##0', 'en_US');
final NumberFormat _cents = NumberFormat('#,##0.00', 'en_US');

String currencySymbol(String currency) => currency.toUpperCase() == 'BDT' ? '৳' : currency.toUpperCase();

/// "৳150,000" (symbol attached); other currencies keep a space: "USD 10".
String _withSymbol(String currency, String amount) {
  final symbol = currencySymbol(currency);
  return symbol.length == 1 ? '$symbol$amount' : '$symbol $amount';
}

/// "1,250" or "12.50" (no currency symbol).
String formatAmount(num amount) =>
    (amount == amount.roundToDouble() ? _whole : _cents).format(amount);

/// "৳1,250" or "৳12.50".
String formatMoney(String currency, num amount) => _withSymbol(currency, formatAmount(amount));

/// "৳40 - 50", "৳40", or "Price on request".
String formatPriceRange(String currency, double? min, double? max) {
  if (min == null) return 'Price on request';
  if (max == null || max == min) return formatMoney(currency, min);
  // Both ends use the same style: "৳10.00 - 12.50", not "৳10 - 12.50".
  final whole = min == min.roundToDouble() && max == max.roundToDouble();
  final f = whole ? _whole : _cents;
  return _withSymbol(currency, '${f.format(min)} - ${f.format(max)}');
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
