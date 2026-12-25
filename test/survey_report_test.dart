import 'package:flutter_test/flutter_test.dart';
import 'package:mybike_app/core/ble/survey_report.dart';

void main() {
  test('che số khung ở cả chữ và hex', () {
    const vin = 'AB1C2DEFGH3J45678';
    expect(redact('xe $vin'), 'xe <SO-KHUNG>');
    expect(describeValue(vin.codeUnits), '17 byte | <SO-KHUNG>');
    expect(describeValue([65, 0]), '2 byte | 41 00 | A.');
  });
}
