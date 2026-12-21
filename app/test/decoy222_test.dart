import 'dart:io';

import 'package:bluegate_vpn/core/decoy222.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/profile_editor.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:flutter_test/flutter_test.dart';

const uuid = '11111111-2222-3333-4444-555555555555';
const direct =
    'vless://$uuid@bluegate.example.workers.dev:443'
    '?security=tls&type=ws&host=bluegate.example.workers.dev'
    '&sni=bluegate.example.workers.dev&path=%2Fws#Direct';

void main() {
  group('decoy222Eligible', () {
    test('accepts Worker/Pages VLESS and Trojan over TCP transports', () {
      expect(decoy222Eligible(direct), isTrue);
      for (final type in ['tcp', 'ws', 'httpupgrade', 'xhttp', 'grpc']) {
        expect(
          decoy222Eligible(
            'vless://$uuid@a.pages.dev:8443?security=tls&type=$type'
            '&sni=a.pages.dev#A',
          ),
          isTrue,
          reason: type,
        );
      }
      expect(
        decoy222Eligible(
          'trojan://secret@a.workers.dev:443?security=tls&type=ws'
          '&host=a.workers.dev#A',
        ),
        isTrue,
      );
    });

    test('rejects Sanaei/Reality/no-TLS/UDP-ish/custom domains', () {
      final rejected = [
        // Direct Sanaei-style: Reality, custom domain.
        'vless://$uuid@sanaei.example.com:443?security=reality&type=tcp'
            '&sni=www.microsoft.com#Direct',
        'vless://$uuid@a.workers.dev:443?type=ws&host=a.workers.dev#A',
        'vless://$uuid@a.workers.dev:443?security=tls&type=kcp'
            '&sni=a.workers.dev#A',
        'vless://$uuid@a.workers.dev:443?security=tls&type=quic'
            '&sni=a.workers.dev#A',
        'vless://$uuid@a.workers.dev:8080?security=tls&type=ws'
            '&sni=a.workers.dev#A',
        // Custom domain merely suspected to be behind Cloudflare.
        'vless://$uuid@cdn.example.com:443?security=tls&type=ws'
            '&host=cdn.example.com&sni=cdn.example.com#Direct',
        'ss://YWVzLTI1Ni1nY206cGFzcw@a.workers.dev:443#A',
        'custom://e30#A',
        'not a link',
      ];
      for (final link in rejected) {
        expect(decoy222Eligible(link), isFalse, reason: link);
      }
    });
  });

  group('decoy222Variant', () {
    test('preserves identity/SNI/Host/Path/port, drops conflicts', () {
      const link =
          'vless://$uuid@bluegate.example.workers.dev:2053'
          '?security=tls&type=ws&host=bluegate.example.workers.dev'
          '&sni=bluegate.example.workers.dev&path=%2Fws'
          '&finalMask=%7B%22tcp%22%3A%5B%5D%7D&ech=example'
          '&fragment=tlshello#Direct';
      final variant = decoy222Variant(link);
      expect(variant, isNotNull);
      final f = parseProfileFields(variant!);
      expect(f.address, decoy222Address);
      expect(f.dialMode, decoy222DialMode);
      expect(f.credential, uuid);
      expect(f.port, 2053);
      expect(f.transport, 'ws');
      expect(f.host, 'bluegate.example.workers.dev');
      expect(f.sni, 'bluegate.example.workers.dev');
      expect(f.path, '/ws');
      expect(f.finalMask, isEmpty);
      expect(f.ech, isEmpty);
      expect(variant.contains('fragment'), isFalse);
      // The original is untouched for fallback.
      expect(parseProfileFields(link).address, 'bluegate.example.workers.dev');
    });

    test('null for ineligible configs', () {
      expect(
        decoy222Variant('vless://$uuid@example.com:443?security=tls#A'),
        isNull,
      );
    });
  });

  group('evaluateDecoy222Platform', () {
    test('kernel gate for Android/Linux', () {
      expect(
        evaluateDecoy222Platform(os: 'android', kernel: '4.14.1').block,
        Decoy222Block.kernelTooOld,
      );
      expect(
        evaluateDecoy222Platform(os: 'android', kernel: '5.10.1').supported,
        isTrue,
      );
      expect(
        evaluateDecoy222Platform(os: 'linux', kernel: '').block,
        Decoy222Block.kernelUnknown,
      );
    });

    test('macOS disabled, Windows 11 amd64 with admin warning', () {
      expect(evaluateDecoy222Platform(os: 'macos').block, Decoy222Block.macos);
      expect(
        evaluateDecoy222Platform(
          os: 'windows',
          windowsBuild: 19045,
          arch: 'windows_x64',
        ).block,
        Decoy222Block.windowsTooOld,
      );
      final win = evaluateDecoy222Platform(
        os: 'windows',
        windowsBuild: 22631,
        arch: 'windows_x64',
        isAdmin: false,
      );
      expect(win.supported, isTrue);
      expect(win.warnWindowsAdmin, isTrue);
    });
  });

  test('toggle persists only inside the sealed license section', () async {
    final dir = await Directory.systemTemp.createTemp('bg-decoy');
    addTearDown(() => dir.delete(recursive: true));
    final store = await XrayProfileStore.load(dir.path);
    store.applyLicense(
      LicenseResult(
        token: 'token',
        info: LicenseInfo(
          planName: 'Pro',
          status: 'active',
          expiryTime: 0,
          usedBytes: 0,
          totalBytes: 0,
          deviceCount: 1,
          deviceCap: 3,
          configsUpdatedAt: 0,
        ),
        configs: [direct],
        // Real signed paid fixture for device token 'token'.
        entitlements: EntitlementState.fromResponse({
          'kind': 'paid',
          'licenseStatus': 'active',
          'entitlements': {for (final e in Entitlement.values) e.name: true},
          'entitlementToken': 'eyJ2IjoyLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoicGFpZCIsInN0YXR1cyI6ImFjdGl2ZSIsImVudGl0bGVtZW50cyI6eyJwZXJzb25hbFByb2ZpbGVzIjp0cnVlLCJhZGRBY2NvdW50Ijp0cnVlLCJjb25uZWN0Qmx1ZUdhdGUiOnRydWUsImNvbm5lY3RQZXJzb25hbCI6dHJ1ZSwicGVyc29uYWxTdWJzY3JpcHRpb25zIjp0cnVlLCJ3aXJlR3VhcmQiOnRydWUsImdyb3Vwc0NoYWlucyI6dHJ1ZSwicm91dGluZ0Ruc0NvcmUiOnRydWUsImJhY2t1cCI6dHJ1ZSwiY29ubmVjdFBzaXBob24iOnRydWUsImNvbm5lY3RNb3ppbGxhIjp0cnVlLCJjb25uZWN0RGVjb3kiOnRydWUsImNvbm5lY3RDYXRhbG9nIjp0cnVlfSwiZGV2aWNlSWQiOiJkMSIsImlhdCI6MTcwMDAwMDAwMDAwMCwiZXhwIjoxODkzNDU2MDAwMDAwfQ.kmykzNbuLBYSxv95Isne9VZ41SLH0xf4Q_9iwGAOyLs',
          'entitlementValidUntil': 1893456000000,
        }, deviceToken: 'token'),
      ),
      selectFirst: true,
    );
    final profile = store.profiles.single;
    expect(store.decoy222EligibleProfile(profile), isTrue);
    store.setDecoy222(profile, true);
    expect(store.decoy222Enabled(profile), isTrue);
    expect(store.decoy222VariantFor(profile), isNotNull);
    // Global fragment is forced off for the decoy attempt only.
    store.fragment = true;
    expect(store.engineOptionsFor(decoy: true)['fragment'], isFalse);
    expect(store.engineOptionsFor(decoy: false)['fragment'], isTrue);
    await store.flushSaves();

    final saved = File('${dir.path}/xray-profiles.json').readAsStringSync();
    expect(saved.contains('decoy222_enabled_ids'), isFalse);
    expect(saved.contains(decoy222Address), isFalse);
    expect(saved.contains('workers.dev'), isFalse);
    expect(store.exportBackupJson().contains('decoy'), isFalse);

    final again = await XrayProfileStore.load(dir.path);
    final restored = again.profiles.single;
    expect(again.decoy222Enabled(restored), isTrue);
    await again.flushSaves();
  });
}
