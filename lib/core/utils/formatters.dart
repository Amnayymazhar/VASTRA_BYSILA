import 'package:intl/intl.dart';
import 'package:vastra_bysila/core/config/app_config.dart';

/// Formats prices and dates consistently wherever they appear in the app.
class AppFormatters {
  const AppFormatters._();

  static final NumberFormat _currency = NumberFormat.currency(
    symbol: AppConfig.currencySymbol,
    decimalDigits: 2,
  );

  static final NumberFormat _compactCurrency = NumberFormat.currency(
    symbol: AppConfig.currencySymbol,
    decimalDigits: 0,
  );

  static final DateFormat _shortDate = DateFormat('MMM d, y');
  static final DateFormat _monthDay = DateFormat('MMM d');

  static String currency(double value) => _currency.format(value);
  static String compactCurrency(double value) => _compactCurrency.format(value);
  static String shortDate(DateTime date) => _shortDate.format(date);
  static String monthDay(DateTime date) => _monthDay.format(date);
}
