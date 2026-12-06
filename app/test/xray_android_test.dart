import 'package:bluegate_vpn/core/xray_android.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseStats reads the core totals', () {
    expect(XrayAndroid.parseStats('123,4567'), (123, 4567));
    expect(XrayAndroid.parseStats('0,0'), (0, 0));
    expect(XrayAndroid.parseStats(''), (0, 0));
    expect(XrayAndroid.parseStats('x,y'), (0, 0));
    expect(XrayAndroid.parseStats('1,2,3'), (0, 0));
  });
}
