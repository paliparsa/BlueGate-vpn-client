import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('routing rule validation mirrors the core', () {
    expect(
      validateRoutingRule(
        XrayRoutingRule(outbound: 'block', domain: ['domain:ads.example']),
      ),
      isNull,
    );
    expect(
      validateRoutingRule(
        XrayRoutingRule(outbound: 'direct', domain: ['geosite:ir']),
      ),
      isNotNull,
    );
    expect(validateRoutingRule(XrayRoutingRule(outbound: 'direct')), isNotNull);
    expect(
      validateRoutingRule(
        XrayRoutingRule(outbound: 'direct', ip: ['203.0.113.0/24']),
      ),
      isNull,
    );
    expect(
      validateRoutingRule(XrayRoutingRule(outbound: 'direct', port: '70000')),
      isNotNull,
    );
  });

  test('routing rules export and import round-trip', () {
    final rules = [
      XrayRoutingRule(
        name: 'Ads',
        outbound: 'block',
        domain: ['domain:ads.example', 'keyword:tracker'],
      ),
      XrayRoutingRule(
        name: 'Bank',
        enabled: false,
        outbound: 'direct',
        ip: ['198.51.100.0/24'],
        port: '443',
        network: 'tcp',
        process: ['firefox'],
      ),
    ];
    final imported = importRoutingRules(exportRoutingRules(rules));
    expect(imported, isNotNull);
    expect(imported!.length, 2);
    expect(imported.first.name, 'Ads');
    expect(imported.last.enabled, isFalse);
    expect(imported.last.process, ['firefox']);
    expect(importRoutingRules('{"rules":[{"outbound":"nope"}]}'), isNull);
    expect(importRoutingRules('not json'), isNull);
  });
}
