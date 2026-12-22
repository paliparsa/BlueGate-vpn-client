import 'dart:convert';

import 'package:bluegate_vpn/core/ed25519.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/profile_editor.dart' show sha256Hex;
import 'package:flutter_test/flutter_test.dart';

List<int> hex(String s) => [
  for (var i = 0; i < s.length; i += 2)
    int.parse(s.substring(i, i + 2), radix: 16),
];

// Shop-shaped fixture tokens signed by an ephemeral key (seed
// discarded; only the public key and tokens are pinned here).
const kid = 'bg1-81d87ce77f83114e';
const pub = 'xGLelEBmojRBYFwk9FqIA5uYKAbykaESZgaIqsRQEVE';
const entToken =
    'eyJhbGciOiJFZERTQSIsInR5cCI6IkJHLUVOVCIsImtpZCI6ImJnMS04MWQ4N2NlNzdmODMxMTRlIn0.eyJ2Ijo0LCJ0eXBlIjoiZW50aXRsZW1lbnQiLCJraW5kIjoicGFpZCIsInN0YXR1cyI6ImFjdGl2ZSIsInJlYXNvbiI6IiIsImVudGl0bGVtZW50cyI6eyJwZXJzb25hbFByb2ZpbGVzIjp0cnVlLCJhZGRBY2NvdW50Ijp0cnVlLCJjb25uZWN0Qmx1ZUdhdGUiOnRydWUsImNvbm5lY3RQZXJzb25hbCI6dHJ1ZSwicGVyc29uYWxTdWJzY3JpcHRpb25zIjp0cnVlLCJjb25uZWN0TW96aWxsYSI6dHJ1ZSwiY29ubmVjdFBzaXBob24iOnRydWUsImNvbm5lY3REZWNveSI6dHJ1ZSwiY29ubmVjdENhdGFsb2ciOnRydWV9LCJhY2Nlc3NTbmFwc2hvdCI6eyJ2ZXJzaW9uIjoxLCJzdGF0dXMiOiJhY3RpdmUiLCJyZWFzb24iOiIiLCJwbGFuTmFtZSI6IlBybyIsInBsYW5LaW5kIjoidm9sdW1lIiwia2luZCI6InBhaWQiLCJ0cmFmZmljTW9kZSI6bnVsbCwiZGVsaXZlcnlNb2RlIjpudWxsLCJjYXRhbG9nQXVkaWVuY2UiOiJib3RoIiwiY29uZmlnc0V4cGVjdGVkIjp0cnVlLCJwdXJjaGFzZWRDb25maWdzRXhwZWN0ZWQiOnRydWUsImR1cmF0aW9uRGF5cyI6MzAsImV4cGlyeVRpbWUiOjE3MDAzNDU2MDAwMDAsInJlbWFpbmluZ01zIjo4NjQwMDAwMCwidXNlZEJ5dGVzIjowLCJzYW5hZWlVc2VkQnl0ZXMiOjAsIndvcmtlclVzZWRCeXRlcyI6MCwidG90YWxCeXRlcyI6NTM2ODcwOTEyMDAsInJlbWFpbmluZ0J5dGVzIjo1MzY4NzA5MTIwMCwidXNhZ2VDb21wbGV0ZSI6dHJ1ZSwidXNhZ2VVbmNlcnRhaW4iOmZhbHNlLCJkZXZpY2VDYXAiOjMsImRldmljZUNvdW50IjoxLCJhY2Nlc3NlcyI6eyJibHVlR2F0ZSI6dHJ1ZSwibW96aWxsYSI6dHJ1ZSwicHNpcGhvbiI6dHJ1ZSwicGVyc29uYWwiOnRydWUsImRlY295Ijp0cnVlLCJjYXRhbG9nIjp0cnVlfSwiZWZmZWN0aXZlQWNjZXNzZXMiOnsiYmx1ZUdhdGUiOnRydWUsIm1vemlsbGEiOnRydWUsInBzaXBob24iOnRydWUsInBlcnNvbmFsIjp0cnVlLCJkZWNveSI6dHJ1ZSwiY2F0YWxvZyI6dHJ1ZX19LCJ1c2FnZUNvbXBsZXRlIjp0cnVlLCJ1c2FnZVVuY2VydGFpbiI6ZmFsc2UsImRldmljZUhhc2giOiI3ZTMwMWU0NDQ3YzRmMzQ3YTc4Yzc0ZjU3ZTEwMmU0NmYwYzA3OWI1YWRjZWRkN2I2NTFhZGJmYzJhYzgyYzI0IiwibGljZW5zZUdlbmVyYXRpb24iOjIsImF1ZCI6ImJsdWVnYXRlLWFwcCIsImlhdCI6MTcwMDAwMDAwMDAwMCwiZXhwIjoxNzAwMjU5MjAwMDAwLCJqdGkiOiJ0ZXN0LWp0aS0xIn0.nBliq6rxOGr1Ye9UAgFw2iJ2mSX6n7vttIwWkTPmV_Zra-eV6fzUNHxLI44iNwvWbGzpz0hugTsg48Rr9d33Ag';
const catToken =
    'eyJhbGciOiJFZERTQSIsInR5cCI6IkJHLUNBVCIsImtpZCI6ImJnMS04MWQ4N2NlNzdmODMxMTRlIn0.eyJ2IjoyLCJ0eXBlIjoiYWV0aGVyLWNhdGFsb2ciLCJraW5kIjoicGFpZCIsImRldmljZUhhc2giOiI3ZTMwMWU0NDQ3YzRmMzQ3YTc4Yzc0ZjU3ZTEwMmU0NmYwYzA3OWI1YWRjZWRkN2I2NTFhZGJmYzJhYzgyYzI0IiwibGljZW5zZUdlbmVyYXRpb24iOjIsInJldmlzaW9uIjo3LCJkZWZhdWx0SWQiOiJjYXQxIiwiaXRlbXNIYXNoIjoiYzE5OTE1MmM1NTRmZjYwOWMzOWJjYWMzMDIxZmM4YTlmMTcyYWNjYWFkZWQ3YWZkNjMxYjVmOWMwNWVlYWMwMyIsIml0ZW1IYXNoZXMiOlt7ImlkIjoiY2F0MSIsImhhc2giOiJjY2FlZDRkZjU3YTFjZGE1ZTM3NjI0MGE2NGRhYjk5ZTIyOTM4NDg5NDIzYmMzODVjMjBmNzFkNDY3NWMzY2EwIn1dLCJhdWQiOiJibHVlZ2F0ZS1hcHAiLCJpYXQiOjE3MDAwMDAwMDAwMDAsImV4cCI6MTcwMDI1OTIwMDAwMCwianRpIjoidGVzdC1qdGktMSJ9.H_uxb-Cv2HPNK2aKgbgl-Xp4FgN_6BXuA8XvTmA5H8cZ_vX9ShYo0QMfM-rN5xHXybo5tdjx5CWfkr1IFK9gDA';
const iat = 1700000000000;
const exp = 1700259200000;

Map<String, Object?> entResponse({String? ed = entToken, bool pin = true}) => {
  'kind': 'paid',
  'licenseStatus': 'active',
  'statusReason': '',
  'entitlements': {
    'personalProfiles': true,
    'addAccount': true,
    'connectBlueGate': true,
    'connectPersonal': true,
    'personalSubscriptions': true,
    'connectMozilla': true,
    'connectPsiphon': true,
    'connectDecoy': true,
    'connectCatalog': true,
  },
  'entitlementValidUntil': exp,
  'entitlementToken': 'legacy.hmac',
  'entitlementTokenEd25519': ed,
  if (pin) 'signingKey': {'alg': 'EdDSA', 'kid': kid, 'publicKey': pub},
  'accessSnapshot': {
    'effectiveAccesses': {
      'blueGate': true,
      'mozilla': true,
      'psiphon': true,
      'personal': true,
      'decoy': true,
      'catalog': true,
    },
  },
};

void main() {
  test('device binding hashes match shop deviceKeyHash derivation', () {
    const clientId = '0123456789abcdef0123456789abcdef';
    final keyHash = sha256Hex(
      utf8.encode('bluegate-license-device:v1:$clientId'),
    );
    expect(
      ed25519DeviceHashes(clientId),
      contains(
        sha256Hex(utf8.encode('bluegate-ed25519-device-key:v1:$keyHash')),
      ),
    );
    expect(ed25519DeviceHashes('other'), isNot(contains(keyHash)));
  });

  group('ed25519Verify (RFC 8032)', () {
    test('vector 1 verifies, tamper and wrong message fail', () {
      final pk = hex(
        'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a',
      );
      final sig = hex(
        'e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e06522490155'
        '5fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b',
      );
      expect(
        ed25519Verify(publicKey: pk, message: const [], signature: sig),
        isTrue,
      );
      final bad = [...sig];
      bad[10] ^= 1;
      expect(
        ed25519Verify(publicKey: pk, message: const [], signature: bad),
        isFalse,
      );
      expect(
        ed25519Verify(publicKey: pk, message: const [1], signature: sig),
        isFalse,
      );
    });

    test('vector 3 verifies; small-order key rejected', () {
      final pk = hex(
        'fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025',
      );
      final sig = hex(
        '6291d657deec24024827e69c3abe01a30ce548a284743a445e3680d7db5ac3ac'
        '18ff9b538d16f290ae67f760984dc6594a7c15e9716ed28dc027beceea1ec40a',
      );
      expect(
        ed25519Verify(publicKey: pk, message: hex('af82'), signature: sig),
        isTrue,
      );
      final identity = [1, ...List.filled(31, 0)];
      expect(
        ed25519Verify(publicKey: identity, message: const [], signature: sig),
        isFalse,
      );
    });

    test('sha512 matches FIPS vectors', () {
      String h(List<int> b) =>
          b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
      expect(
        h(sha512(utf8.encode('abc'))),
        'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a'
        '2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f',
      );
      expect(
        h(sha512(const [])),
        'cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce'
        '47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e',
      );
    });
  });

  group('shop Ed25519 entitlement (security package 2)', () {
    test('valid token + pin opens gates, offline round-trip holds', () {
      final st = EntitlementState.fromResponse(
        entResponse(),
        deviceToken: 'tok',
        deviceId: 'dev1',
      )!;
      expect(st.signatureValid, isTrue);
      expect(st.signingKeys, {kid: pub});
      // Fixture window is in the past; rewind the persisted
      // high-water mark to issuance for the offline checks.
      final stored = st.toJson()
        ..['last_seen_at'] = iat
        ..['received_at'] = iat;
      final restored = EntitlementState.fromJson(
        stored,
        deviceToken: 'tok',
        deviceId: 'dev1',
      )!;
      expect(
        restored.allows(
          Entitlement.connectPsiphon,
          DateTime.fromMillisecondsSinceEpoch(iat + 1000),
        ),
        isTrue,
      );
      // Expired window closes even with a valid signature.
      expect(
        restored.allows(
          Entitlement.connectPsiphon,
          DateTime.fromMillisecondsSinceEpoch(exp + 1),
        ),
        isFalse,
      );
      expect(restored.signatureValid, isTrue);
      expect(restored.signingKeys, {kid: pub});
    });

    test('forged/tampered/wrong-device token locks, no HMAC fallback', () {
      final parts = entToken.split('.');
      final tampered =
          '${parts[0]}.${parts[1]}.${parts[2].replaceRange(0, 2, 'AA')}';
      for (final bad in [tampered, catToken]) {
        final st = EntitlementState.fromResponse(
          entResponse(ed: bad),
          deviceToken: 'tok',
          deviceId: 'dev1',
        )!;
        expect(st.signatureValid, isFalse);
      }
      final wrongDevice = EntitlementState.fromResponse(
        entResponse(),
        deviceToken: 'tok',
        deviceId: 'other-device',
      )!;
      expect(wrongDevice.signatureValid, isFalse);
      // Unpinned kid (attacker keypair) never verifies.
      final unpinned = EntitlementState.fromResponse(
        entResponse(pin: false),
        deviceToken: 'tok',
        deviceId: 'dev1',
      )!;
      expect(unpinned.signatureValid, isFalse);
    });

    test('downgrade after pinning locks; pre-key HMAC state untouched', () {
      final pinned = EntitlementState.fromResponse(
        entResponse(),
        deviceToken: 'tok',
        deviceId: 'dev1',
      )!;
      // Shop key revoked / answer stripped of Ed25519: open HMAC
      // state must not inherit trust once pinned.
      final stripped = EntitlementState(
        kind: 'paid',
        status: 'active',
        open: {for (final e in Entitlement.values) e: true},
        validUntil: exp,
        token: 'legacy.hmac',
        signatureValid: true,
      ).withPreviousPins(pinned.signingKeys);
      expect(stripped.signatureValid, isFalse);
      expect(stripped.signingKeys, {kid: pub});
      // No pins anywhere: transition state passes through as-is.
      final legacy = EntitlementState(
        kind: 'paid',
        status: 'active',
        open: {for (final e in Entitlement.values) e: true},
        validUntil: exp,
        token: 'legacy.hmac',
        signatureValid: true,
      ).withPreviousPins(const {});
      expect(legacy.signatureValid, isTrue);
    });

    test('verifyEd25519Token rejects legacy HMAC shape and wrong typ', () {
      expect(
        verifyEd25519Token('a.b', {kid: pub}, typ: 'BG-ENT', deviceId: 'dev1'),
        isNull,
      );
      expect(
        verifyEd25519Token(
          entToken,
          {kid: pub},
          typ: 'BG-CAT',
          deviceId: 'dev1',
        ),
        isNull,
      );
      expect(
        verifyEd25519Token(
          entToken,
          {kid: pub},
          typ: 'BG-ENT',
          deviceId: 'dev1',
        ),
        isNotNull,
      );
    });
  });

  group('shop Ed25519 catalog', () {
    Map<String, Object?> catResponse({String? ed = catToken}) => {
      'kind': 'paid',
      'signingKey': {'alg': 'EdDSA', 'kid': kid, 'publicKey': pub},
      'aetherCatalog': {
        'revision': 7,
        'defaultId': 'cat1',
        'items': [
          {
            'id': 'cat1',
            'remark': 'FASTEST',
            'config': {'schemaVersion': 2, 'protocol': 'masque'},
          },
        ],
        'token': 'legacy.hmac',
        'tokenEd25519': ed,
        'expiresAt': exp,
      },
    };

    test('valid catalog token is trusted and round-trips offline', () {
      final st = AetherCatalogState.fromResponse(
        catResponse(),
        deviceToken: 'tok',
        deviceId: 'dev1',
      )!;
      expect(st.signatureValid, isTrue);
      final stored = st.toJson()
        ..['last_seen_at'] = iat
        ..['received_at'] = iat;
      final restored = AetherCatalogState.fromJson(
        stored,
        deviceToken: 'tok',
        deviceId: 'dev1',
      )!;
      expect(
        restored.trusted(DateTime.fromMillisecondsSinceEpoch(iat + 1000)),
        isTrue,
      );
      expect(restored.signatureValid, isTrue);
      expect(restored.signingKeys, {kid: pub});
    });

    test('tampered item or downgrade catalog is untrusted', () {
      final tampered = catResponse();
      ((tampered['aetherCatalog'] as Map)['items'] as List)[0] = {
        'id': 'cat1',
        'remark': 'EVIL',
        'config': {'schemaVersion': 2, 'protocol': 'masque'},
      };
      expect(
        AetherCatalogState.fromResponse(
          tampered,
          deviceToken: 'tok',
          deviceId: 'dev1',
        )!.signatureValid,
        isFalse,
      );
      // Pinned shop, Ed25519 stripped: no HMAC fallback.
      final stripped = AetherCatalogState.fromResponse(
        catResponse(ed: null),
        deviceToken: 'tok',
        deviceId: 'dev1',
      )!;
      expect(stripped.signatureValid, isFalse);
    });
  });
}
