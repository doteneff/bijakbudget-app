import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _number = NumberFormat.decimalPattern('id_ID');

String rupiah(num value) =>
    '${value < 0 ? '−' : ''}Rp ${_number.format(value.abs().round())}';

String apiDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
String apiMonth(DateTime d) => DateFormat('yyyy-MM').format(d);
String longDate(DateTime d) =>
    DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);
String mediumDate(DateTime d) =>
    DateFormat('EEE, d MMM yyyy', 'id_ID').format(d);
String shortDate(DateTime d) => DateFormat('d MMM', 'id_ID').format(d);
String monthName(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);

String percent(double share) =>
    share > 0 && share < 0.01 ? '<1%' : '${(share * 100).round()}%';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Reads an amount typed with thousands separators. Rupiah has no decimals here.
double parseAmount(String text) =>
    double.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

String formatAmountInput(num value) =>
    value == 0 ? '' : _number.format(value.round());

class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 13) return oldValue;
    final text = digits.isEmpty ? '' : _number.format(int.parse(digits));
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
