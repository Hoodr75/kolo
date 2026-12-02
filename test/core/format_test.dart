import 'package:flutter_test/flutter_test.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/shared/widgets/sheet.dart';

void main() {
  group('Money', () {
    test('formats kobo as whole naira', () {
      expect(Money.format(1850000), '₦18,500');
      expect(Money.format(1850050, exact: true), '₦18,500.50');
      expect(Money.format(0), '₦0');
    });

    test('signs with a true minus', () {
      expect(Money.signed(-1850000), '−₦18,500');
      expect(Money.signed(25000000), '+₦250,000');
    });

    test('speaks amounts for screen readers', () {
      expect(Money.spoken(1850000), '18,500 naira');
      expect(Money.spoken(-500), 'minus 5 naira');
    });

    test('parses typed naira into kobo', () {
      expect(Money.parseNaira('250,000'), 25000000);
      expect(Money.parseNaira(''), isNull);
      expect(Money.parseNaira('abc'), isNull);
      expect(Money.parseNaira('9' * 13), isNull);
    });
  });

  test('NairaInputFormatter groups digits and drops junk', () {
    final f = NairaInputFormatter();
    TextEditingValue type(String s) =>
        f.formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: s));
    expect(type('250000').text, '250,000');
    expect(type('00012a3').text, '123');
    expect(
      type('12345678901').text,
      '',
      reason: 'over 10 digits keeps the old value',
    );
  });

  test('ordinals', () {
    expect([1, 2, 3, 11, 12, 13, 21, 22, 25].map(Dates.ordinal).toList(), [
      '1st',
      '2nd',
      '3rd',
      '11th',
      '12th',
      '13th',
      '21st',
      '22nd',
      '25th',
    ]);
  });
}
