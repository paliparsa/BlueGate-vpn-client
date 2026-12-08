import 'package:bluegate_vpn/ui/overview_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('homeConfigName (package 3, v1.45.0)', () {
    test('strips flag, separator and raw shop id', () {
      expect(homeConfigName('🇳🇴 | bg_6051585525_3066e9c6'), '');
      expect(homeConfigName('🇳🇴 Norway | bg_6051585525_3066e9c6'), 'Norway');
    });

    test('keeps a clean name untouched', () {
      expect(homeConfigName('Frankfurt 1'), 'Frankfurt 1');
      expect(homeConfigName(''), '');
    });
  });
}
