import 'package:intl/intl.dart';

class FormatUtils {
  FormatUtils._();

  static String currency(double value, {String symbol = '₹'}) {
    final formatter = NumberFormat('#,##0.00');
    return '$symbol${formatter.format(value)}';
  }

  static String qty(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }

  static String dateTime(DateTime dt) => DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  static String shortDate(DateTime dt) => DateFormat('dd MMM, HH:mm').format(dt);
}
