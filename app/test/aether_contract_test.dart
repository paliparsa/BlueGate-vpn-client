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
          'state': 'found',
          'endpoint': '162.159.198.2:443',
          'started_at': 1000,
          'updated_at': 66000,
          'elapsed_ms': 65000,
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
    expect(status.actions.scan.found, isTrue);
    expect(status.actions.scan.endpoint, '162.159.198.2:443');
    expect(status.actions.scan.elapsedMs, 65000);
    expect(
      status.actions.scan.elapsedAt(
        DateTime.fromMillisecondsSinceEpoch(999999),
      ),
      const Duration(seconds: 65),
    );
    expect(status.settings.route, 'warp-psiphon');
    expect(status.settings.protocolSettings()['endpoint'], isNotEmpty);
    expect(status.busy, isFalse);
  });
}
