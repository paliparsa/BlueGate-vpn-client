import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:bluegate_vpn/app_settings.dart';
import 'package:bluegate_vpn/core/announcements.dart';
import 'package:bluegate_vpn/update_manifest.dart';

Map<String, Object?> manifest({
  Object? announcements = const [],
  Object? latest = const {
    'version': '1.90.0',
    'url': 'https://t.me/BgVPNUp',
  },
}) => {'announcements': announcements, 'latest': latest};

Map<String, Object?> notice(String id) => {
  'id': id,
  'revision': 1,
  'enabled': true,
  'title': {'en': 'Service notice', 'fa': 'اطلاعیه'},
  'message': {'en': 'A service message.', 'fa': 'متن اطلاعیه'},
  'display': {'mode': 'once'},
  'dismissible': true,
};

void main() {
  test('a newer latest version becomes a one-time notice with the release page', () {
    final parsed = parseUpdateManifest(
      manifest(announcements: [notice('maintenance')]),
      currentVersion: '1.89.3',
    )!;
    expect(parsed.latestVersion, '1.90.0');
    expect(parsed.announcements.map((a) => a.id), [
      'maintenance',
      'update-1.90.0',
    ]);
    final update = parsed.announcements.last;
    expect(update.mode, 'once');
    expect(update.action?.type, 'open_url');
    expect(
      update.action?.url,
      'https://t.me/BgVPNUp',
    );
    expect(translated(update.title, 'fa'), contains('1.90.0'));
    expect(translated(update.title, 'fr'), contains('1.90.0'));
  });

  test('the version notice is seen once per version, a newer one shows again', () {
    final settings = AppSettings();
    AnnouncementStore open() =>
        AnnouncementStore(settings, os: 'windows', version: '1.89.3');
    var store = open();
    store.receive(
      parseUpdateManifest(manifest(), currentVersion: '1.89.3')!.announcements,
    );
    expect(store.visible.single.id, 'update-1.90.0');
    store.presented(store.visible.single);
    store.dispose();

    store = open();
    store.receive(
      parseUpdateManifest(manifest(), currentVersion: '1.89.3')!.announcements,
    );
    expect(store.visible, isEmpty);
    store.receive(
      parseUpdateManifest(
        manifest(
          latest: {
            'version': '1.91.0',
            'url': 'https://example.com/releases',
          },
        ),
        currentVersion: '1.89.3',
      )!.announcements,
    );
    expect(store.visible.single.id, 'update-1.91.0');
    store.dispose();
  });

  test('equal or older latest versions make no notice', () {
    for (final version in ['1.90.0', '1.89.9', '1.9.0']) {
      final parsed = parseUpdateManifest(
        manifest(
          latest: {'version': version, 'url': 'https://example.com/r'},
        ),
        currentVersion: '1.90.0',
      )!;
      expect(parsed.latestVersion, version);
      expect(parsed.announcements, isEmpty, reason: version);
    }
  });

  test('an invalid latest section is ignored, announcements survive', () {
    for (final latest in [
      {'version': 'v1.90', 'url': 'https://example.com/r'},
      {'version': 190, 'url': 'https://example.com/r'},
      {'version': '1.90.0', 'url': 'javascript:alert(1)'},
      {'version': '1.90.0', 'url': 'http://example.com/r'},
      {'version': '1.90.0'},
      'not a map',
      null,
    ]) {
      final parsed = parseUpdateManifest(
        manifest(announcements: [notice('n')], latest: latest),
        currentVersion: '1.89.3',
      )!;
      expect(parsed.latestVersion, isNull, reason: '$latest');
      expect(parsed.announcements.map((a) => a.id), ['n']);
    }
  });

  test('a non-object root is not a manifest, bad entries do not hide good ones', () {
    expect(parseUpdateManifest(null, currentVersion: '1.0.0'), isNull);
    expect(parseUpdateManifest('[]', currentVersion: '1.0.0'), isNull);
    expect(parseUpdateManifest([1, 2], currentVersion: '1.0.0'), isNull);
    final parsed = parseUpdateManifest(
      manifest(
        announcements: [
          {'id': 'bad'},
          notice('good'),
        ],
        latest: null,
      ),
      currentVersion: '1.0.0',
    )!;
    expect(parsed.announcements.map((a) => a.id), ['good']);
  });

  test('a manifest announcement with the update id is not duplicated', () {
    final parsed = parseUpdateManifest(
      manifest(announcements: [notice('update-1.90.0')]),
      currentVersion: '1.89.3',
    )!;
    expect(parsed.announcements, hasLength(1));
    expect(parsed.announcements.single.action, isNull);
  });

  test('fetch falls back to the mirror and stays silent when both fail', () async {
    final asked = <String>[];
    Future<String?> fetch(Uri url) async {
      asked.add(url.toString());
      if (url.host == 'raw.githubusercontent.com') return 'not json';
      return jsonEncode(manifest());
    }

    final parsed = await fetchUpdateManifest(
      currentVersion: '1.89.3',
      fetch: fetch,
    );
    expect(asked, updateManifestUrls);
    expect(parsed?.latestVersion, '1.90.0');

    final none = await fetchUpdateManifest(
      currentVersion: '1.89.3',
      fetch: (_) async => null,
    );
    expect(none, isNull);
  });

  test('fetch stops at the first valid manifest', () async {
    var calls = 0;
    final parsed = await fetchUpdateManifest(
      currentVersion: '1.90.0',
      fetch: (_) async {
        calls++;
        return jsonEncode(manifest());
      },
    );
    expect(calls, 1);
    expect(parsed?.announcements, isEmpty);
  });

  test('the fetch is due at most once a day', () {
    final now = DateTime.utc(2027, 1, 1, 12);
    expect(updateManifestDue(null, now), isTrue);
    expect(
      updateManifestDue(now.subtract(const Duration(hours: 23)), now),
      isFalse,
    );
    expect(
      updateManifestDue(now.subtract(const Duration(hours: 24)), now),
      isTrue,
    );
    expect(updateManifestDue(now.add(const Duration(hours: 1)), now), isTrue);
  });
}
