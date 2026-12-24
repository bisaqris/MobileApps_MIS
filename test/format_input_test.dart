import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mis_app/core/utils/format_input.dart';
import 'package:mis_app/core/utils/form_validation.dart';

void main() {
  group('parseFormattedNumber', () {
    test('parses plain integer', () {
      expect(parseFormattedNumber('1234'), 1234);
    });

    test('parses Indonesian thousands grouping', () {
      expect(parseFormattedNumber('25.000.000'), 25000000);
      expect(parseFormattedNumber('1.500.000'), 1500000);
    });

    test('parses comma decimal with dot grouping', () {
      expect(parseFormattedNumber('1.500.000,5'), 1500000.5);
    });

    test('parses plain decimal', () {
      expect(parseFormattedNumber('1234.5'),
          12345); // dot = thousands by convention
    });

    test('returns null for empty/invalid', () {
      expect(parseFormattedNumber(''), isNull);
      expect(parseFormattedNumber('   '), isNull);
      expect(parseFormattedNumber('abc'), isNull);
    });
  });

  group('formatInputNumber', () {
    test('groups integer with dots', () {
      expect(formatInputNumber(25000000), '25.000.000');
      expect(formatInputNumber(1500000), '1.500.000');
      expect(formatInputNumber(0), '0');
    });

    test('uses comma for decimals', () {
      expect(formatInputNumber(1500000.5), '1.500.000,5');
    });

    test('round-trips', () {
      const values = [0, 7, 42, 999, 1000, 1234567, 25000000, 1500000.5];
      for (final v in values) {
        expect(parseFormattedNumber(formatInputNumber(v)), v);
      }
    });
  });

  group('ThousandsNumberFormatter', () {
    final formatter = const ThousandsNumberFormatter();

    TextEditingValue edit(String raw, int caret) => TextEditingValue(
          text: raw,
          selection: TextSelection.collapsed(offset: caret),
        );

    test('groups digits and keeps caret at end', () {
      final result = formatter.formatEditUpdate(
        edit('', 0),
        edit('1234567', 7),
      );
      expect(result.text, '1.234.567');
      expect(result.selection.baseOffset, '1.234.567'.length);
    });

    test('keeps caret when appending after a grouping dot', () {
      final result = formatter.formatEditUpdate(
        edit('1.234', 5),
        edit('1.2345', 6),
      );
      expect(result.text, '12.345');
      expect(result.selection.baseOffset, 6);
    });

    test('accepts decimal comma', () {
      final result = formatter.formatEditUpdate(
        edit('', 0),
        edit('1500000,5', 9),
      );
      expect(result.text, '1.500.000,5');
      expect(result.selection.baseOffset, '1.500.000,5'.length);
    });
  });

  group('form_validation', () {
    test('percentValidator enforces 0..100', () {
      expect(percentValidator('50'), isNull);
      expect(percentValidator('0'), isNull);
      expect(percentValidator('100'), isNull);
      expect(percentValidator('-1'), isNotNull);
      expect(percentValidator('101'), isNotNull);
      expect(percentValidator('abc'), isNotNull);
    });

    test('urlValidator requires http(s) host', () {
      expect(urlValidator('https://contoh.com'), isNull);
      expect(urlValidator('http://contoh.com/path'), isNull);
      expect(urlValidator('tes'), isNotNull);
      expect(urlValidator('google'), isNotNull);
      expect(urlValidator('ftp://contoh.com'), isNotNull);
      expect(urlValidator(''), isNotNull);
    });
  });
}
