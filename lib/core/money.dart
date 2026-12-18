/// Money is stored as integer piastres (1 EGP = 100 piastres) so that no
/// floating point rounding error can ever reach a receipt or a shift report.
class Money {
  const Money._();

  static const String currency = 'ج.م';

  /// 123456 -> "1,234.56 ج.م"
  static String format(int piastres, {bool withCurrency = true}) {
    final negative = piastres < 0;
    final abs = piastres.abs();
    final pounds = abs ~/ 100;
    final cents = abs % 100;
    final grouped = _group(pounds.toString());
    final text = '$grouped.${cents.toString().padLeft(2, '0')}';
    final signed = negative ? '-$text' : text;
    return withCurrency ? '$signed $currency' : signed;
  }

  /// "12.5" or "12,5" or "12" -> 1250 piastres. Returns null when invalid.
  static int? parse(String input) {
    final cleaned = input.trim().replaceAll(',', '.').replaceAll(' ', '');
    if (cleaned.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
    if (match == null) return null;
    final pounds = int.parse(match.group(1)!);
    final fraction = match.group(2);
    final cents = fraction == null ? 0 : int.parse(fraction.padRight(2, '0'));
    return pounds * 100 + cents;
  }

  /// 1250 -> "12.50" without the currency, for text fields.
  static String plain(int piastres) {
    final sign = piastres < 0 ? '-' : '';
    final abs = piastres.abs();
    return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
  }

  /// Arabic count of items: 1 -> "صنف واحد", 2 -> "صنفين", 3-10 -> "3 أصناف".
  static String items(int count) {
    if (count == 1) return 'صنف واحد';
    if (count == 2) return 'صنفين';
    if (count >= 3 && count <= 10) return '$count أصناف';
    return '$count صنفًا';
  }

  static String _group(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
