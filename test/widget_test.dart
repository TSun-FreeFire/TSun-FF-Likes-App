import 'package:flutter_test/flutter_test.dart';
import 'package:tsun_controller/api.dart';

void main() {
  test('fmtNum formats thousands', () {
    expect(fmtNum(0), '0');
    expect(fmtNum(220), '220');
    expect(fmtNum(1234567), '1,234,567');
  });
  test('asInt handles strings and nulls', () {
    expect(asInt(null), 0);
    expect(asInt('42'), 42);
    expect(asInt(3.9), 3);
  });
  test('default base url is the public dashboard', () {
    expect(kDefaultBaseUrl, 'https://likes.tsunstudio.cyou');
    expect(kServers, containsAll(['PK', 'IND', 'BR', 'US', 'SAC', 'NA', 'BD', 'RU']));
  });
}
