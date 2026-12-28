import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final DateFormat _uiDateFormat = DateFormat('dd/MM/yyyy', 'id_ID');
  static final DateFormat _dbDateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _monthYearFormat = DateFormat('MMMM yyyy', 'id_ID');

  static String formatRupiah(int amount) {
    return _rupiahFormat.format(amount);
  }

  static String formatDateUi(DateTime date) {
    return _uiDateFormat.format(date);
  }

  static String formatMonthYear(DateTime date) {
    return _monthYearFormat.format(date);
  }

  static String formatDateDb(DateTime date) {
    return _dbDateFormat.format(date);
  }

  static DateTime parseDbDate(String dateStr) {
    return _dbDateFormat.parseStrict(dateStr);
  }

  static String nowIso() {
    return DateTime.now().toIso8601String();
  }
}
