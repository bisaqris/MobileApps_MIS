import 'package:flutter/services.dart';

/// Parses a user-entered number that may be formatted with Indonesian
/// conventions: `.` as thousands separator and `,` as decimal separator.
///
/// Returns `null` when the string cannot be parsed as a number.
double? parseFormattedNumber(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return null;

  // Drop spaces and currency labels.
  s = s.replaceAll(RegExp(r'[\sRp]'), '');
  if (s.isEmpty) return null;

  final lastComma = s.lastIndexOf(',');
  final lastDot = s.lastIndexOf('.');
  String intPart;
  String decPart;

  if (lastComma >= 0 && lastDot >= 0) {
    if (lastComma > lastDot) {
      // comma = decimal, dots = thousands
      decPart = s.substring(lastComma + 1).replaceAll(RegExp(r'[^0-9]'), '');
      intPart = s.substring(0, lastComma).replaceAll('.', '');
    } else {
      // dot = decimal, commas = thousands
      decPart = s.substring(lastDot + 1).replaceAll(RegExp(r'[^0-9]'), '');
      intPart = s.substring(0, lastDot).replaceAll(',', '');
    }
  } else if (lastComma >= 0) {
    // only comma -> decimal
    decPart = s.substring(lastComma + 1).replaceAll(RegExp(r'[^0-9]'), '');
    intPart = s.substring(0, lastComma).replaceAll(RegExp(r'[.,]'), '');
  } else if (lastDot >= 0) {
    // only dots -> thousands separators (canonical formatter convention)
    intPart = s.replaceAll('.', '');
    decPart = '';
  } else {
    intPart = s.replaceAll(RegExp(r'[^0-9-]'), '');
    decPart = '';
  }

  final normalized = '$intPart.$decPart';
  return double.tryParse(normalized);
}

/// Parses a plain (unformatted) number, accepting a comma as decimal separator.
double? parsePlainNumber(String raw) {
  final s = raw.trim().replaceAll(',', '.');
  if (s.isEmpty) return null;
  return double.tryParse(s);
}

/// Formats a number for display inside a text field using Indonesian grouping
/// (`1.234.567,5`). Integers use no decimal separator.
String formatInputNumber(num value) {
  final v = value.toDouble();
  final negative = v < 0;
  final abs = v.abs();
  final isInt = abs == abs.roundToDouble();
  final s = isInt ? abs.toInt().toString() : abs.toString();
  final parts = s.split('.');
  final intDigits = parts.first;
  final dec = parts.length > 1 ? parts[1] : '';
  final grouped = _groupDigits(intDigits);
  final body = dec.isEmpty ? grouped : '$grouped,$dec';
  return negative ? '-$body' : body;
}

String _groupDigits(String digits) {
  final buf = StringBuffer();
  int count = 0;
  for (int i = digits.length - 1; i >= 0; i--) {
    if (count > 0 && count % 3 == 0) buf.write('.');
    buf.write(digits[i]);
    count++;
  }
  return buf.toString().split('').reversed.join();
}

bool _isDigitChar(String ch) {
  if (ch.length != 1) return false;
  final code = ch.codeUnitAt(0);
  return code >= 48 && code <= 57;
}

/// A [TextInputFormatter] that keeps the value grouped with `.` thousands
/// separators and a single `,` decimal separator while preserving the caret.
class ThousandsNumberFormatter extends TextInputFormatter {
  const ThousandsNumberFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text;
    final cleaned = _clean(raw);
    final formatted = _format(cleaned);
    if (formatted == raw) return newValue;

    final caret = _caretFor(raw, newValue.selection.baseOffset, formatted);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: caret),
    );
  }

  static String _clean(String raw) {
    final lastComma = raw.lastIndexOf(',');
    if (lastComma < 0) {
      return raw.replaceAll(RegExp(r'[^0-9]'), '');
    }
    final before = raw
        .substring(0, lastComma)
        .replaceAll(RegExp(r'[^0-9]'), '');
    final after = raw
        .substring(lastComma + 1)
        .replaceAll(RegExp(r'[^0-9]'), '');
    return '$before,$after';
  }

  static String _format(String cleaned) {
    if (cleaned.isEmpty) return '';
    final comma = cleaned.indexOf(',');
    final intPart =
        comma < 0 ? cleaned : cleaned.substring(0, comma);
    final decPart = comma < 0 ? '' : cleaned.substring(comma + 1);
    final grouped = _groupDigits(intPart);
    return decPart.isEmpty ? grouped : '$grouped,$decPart';
  }

  static int _significantBefore(String s, int offset) {
    int count = 0;
    for (int i = 0; i < offset && i < s.length; i++) {
      final String ch = s[i];
      if (ch == ',' || _isDigitChar(ch)) count++;
    }
    return count;
  }

  static int _indexAfterSignificant(String formatted, int count) {
    if (count == 0) {
      for (int i = 0; i < formatted.length; i++) {
        final String ch = formatted[i];
        if (ch == ',' || _isDigitChar(ch)) return i;
      }
      return 0;
    }
    int seen = 0;
    for (int i = 0; i < formatted.length; i++) {
      final String ch = formatted[i];
      if (ch == ',' || _isDigitChar(ch)) {
        seen++;
        if (seen == count) return i + 1;
      }
    }
    return formatted.length;
  }

  static int _caretFor(String raw, int caretOffset, String formatted) {
    final count = _significantBefore(raw, caretOffset);
    return _indexAfterSignificant(formatted, count);
  }
}