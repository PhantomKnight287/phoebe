import 'package:flutter/services.dart';

import '../../domain/money.dart';

/// Rupees as they are typed: commas in the Indian places, at most two
/// decimals. An edit that would not be an amount is refused.
class MoneyInputFormatter extends TextInputFormatter {
  static final RegExp _separators = RegExp(r'[₹,\s]');
  static final RegExp _typing = RegExp(r'^\d{0,9}(?:\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    String raw = newValue.text.replaceAll(_separators, '');
    // Characters that stay put, left of the cursor.
    int left = newValue.text
        .substring(0, newValue.selection.isValid ? newValue.selection.end : newValue.text.length)
        .replaceAll(_separators, '')
        .length;

    // Backspace over a comma means the digit before it.
    final bool onlyComma = raw == oldValue.text.replaceAll(_separators, '') &&
        newValue.text.length == oldValue.text.length - 1 &&
        oldValue.selection.isCollapsed &&
        newValue.selection.end < oldValue.selection.end;
    if (onlyComma && left > 0) {
      raw = raw.replaceRange(left - 1, left, '');
      left--;
    }

    if (raw.startsWith('.')) {
      raw = '0$raw';
      left++;
    }
    // Not while deleting: the zeros of "1,00,000" wait for a new first digit.
    final bool typed = newValue.text.length >= oldValue.text.length;
    while (typed && raw.length > 1 && raw[0] == '0' && raw[1] != '.') {
      raw = raw.substring(1);
      if (left > 0) left--;
    }
    if (!_typing.hasMatch(raw)) return oldValue;
    if (raw.isEmpty) return const TextEditingValue(selection: TextSelection.collapsed(offset: 0));

    final String text = groupTyped(raw);
    int offset = 0;
    for (int seen = 0; seen < left; offset++) {
      if (text[offset] != ',') seen++;
    }
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: offset));
  }
}
