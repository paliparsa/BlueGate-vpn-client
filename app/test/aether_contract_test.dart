import 'package:bluegate_vpn/core/aether.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('aether status contract parses actions and settings', () {
    final status = AetherStatus.fromJson({
      'phase': 'stopped',
      'route': 'warp-psiphon',
      'protocol': 'masque',
      'requested_region': 'RO',
      'available_regions': ['DE', 'RO'],
      'actual_region': '',
      'psiphon_config_source': 'public-bootstrap',
      'preset': 'FASTEST! (Psiphon)',
      'actions': {
        'renew_warp_key': {'state': 'done'},
        'scan_endpoints': {
          'state': 'done',
          'done': 2,
          'total': 2,
          'results': [
            {
              'endpoint': '162.159.198.2:443',
              'latency_ms': 120,
              'success': true,
              'protocol': 'masque',
              'transport': 'h2',
              'ip_version': 'v4',
              'slot': 'endpoint',
            },
          ],
        },
      },
      'settings': {
        'schemaVersion': 2,
        'route': 'warp-psiphon',
        'protocol': 'masque',
        'psiphonRegion': 'RO',
        'masque': {'transport': 'h2', 'endpoint': '162.159.198.60:500'},
      },
    });
    expect(status.psiphonConfigSource, 'public-bootstrap');
    expect(status.actions.scan.results.single.success, isTrue);
    expect(status.actions.scan.progress, 1);
    expect(status.settings.route, 'warp-psiphon');
    expect(status.settings.protocolSettings()['endpoint'], isNotEmpty);
    expect(status.busy, isFalse);
  });
}
