import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'core/announcements.dart';

/// The public metadata file the app reads for announcements and the
/// latest-version notice: the same file (and the same two addresses,
/// GitHub raw first, jsDelivr mirror second) the core reads its relay
/// list from. Notification only: the app never downloads or installs a
/// new version itself (owner decision); the notice opens the release
/// page in the browser and the user installs by hand.
const updateManifestUrls = [
  'https://raw.githubusercontent.com/paliparsa/update-manifests/main/BlueGate-vpn-client/updates.json',
  'https://cdn.jsdelivr.net/gh/paliparsa/update-manifests@main/BlueGate-vpn-client/updates.json',
];

/// How often the manifest is fetched at most.
const updateManifestInterval = Duration(hours: 24);

/// The manifest is small; anything larger is not it.
const _maxManifestBytes = 512 * 1024;

/// Whether a fetch is due: never fetched, or the interval has passed.
/// A timestamp in the future (clock moved) counts as due.
bool updateManifestDue(DateTime? fetchedAt, DateTime now) =>
    fetchedAt == null ||
    now.isBefore(fetchedAt) ||
    now.difference(fetchedAt) >= updateManifestInterval;

/// What one manifest said: its announcements, with a synthesized
/// latest-version notice appended when [latestVersion] is newer than
/// the running app.
class UpdateManifest {
  const UpdateManifest(this.announcements, {this.latestVersion});

  final List<Announcement> announcements;

  /// The manifest's latest version when it was valid, else null. It is
  /// reported even when it is not newer than the running app.
  final String? latestVersion;
}

/// Parses a decoded manifest root. Returns null only when the root is
/// not a JSON object; bad sections are ignored, so one broken entry
/// never hides the rest. Pure: no network, no clock.
UpdateManifest? parseUpdateManifest(
  Object? root, {
  required String currentVersion,
}) {
  if (root is! Map<String, Object?>) return null;
  final items = [...parseAnnouncements(root['announcements'])];
  String? latestVersion;
  final latest = root['latest'];
  if (latest is Map<String, Object?> &&
      validUpdateVersion(latest['version']) &&
      validUpdateUrl(latest['url'])) {
    latestVersion = latest['version']! as String;
    if (newerVersion(latestVersion, currentVersion)) {
      final notice = Announcement.fromJson({
        // The version is part of the id, so seen/acknowledged state is
        // per version: this notice shows once, a newer one shows again.
        'id': 'update-$latestVersion',
        'revision': 1,
        'enabled': true,
        'priority': 50,
        'type': 'info',
        'title': {
          'en': 'BlueGate VPN $latestVersion is available',
          'fa': 'نسخه $latestVersion بلوگیت منتشر شد',
        },
        'message': {
          'en':
              'You are running $currentVersion. Updates are posted on the '
              'BlueGate Telegram channel; download the new version there '
              'and install it over this one; '
              'your login and settings are kept.',
          'fa':
              'نسخه فعلی شما $currentVersion است. آپدیت‌ها در کانال تلگرام '
              'بلوگیت منتشر می‌شوند؛ نسخه جدید را از آنجا دانلود و روی '
              'همین نسخه نصب کنید؛ '
              'ورود و تنظیمات شما حفظ می‌شود.',
        },
        'display': {'mode': 'once'},
        'dismissible': true,
        'action': {
          'type': 'open_url',
          'label': {'en': 'Open Telegram channel', 'fa': 'باز کردن کانال تلگرام'},
          'url': latest['url'],
        },
      });
      if (notice != null && items.every((a) => a.id != notice.id)) {
        items.add(notice);
      }
    }
  }
  return UpdateManifest(List.unmodifiable(items), latestVersion: latestVersion);
}

/// Fetches one address's body, or null on any failure.
typedef ManifestFetcher = Future<String?> Function(Uri url);

Future<String?> _fetchManifestBody(Uri url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final request = await client
        .getUrl(url)
        .timeout(const Duration(seconds: 8));
    request.headers.set(HttpHeaders.userAgentHeader, 'BlueGate VPN');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(
      const Duration(seconds: 8),
    );
    if (response.statusCode != 200) return null;
    final bytes = <int>[];
    await for (final chunk in response.timeout(const Duration(seconds: 8))) {
      bytes.addAll(chunk);
      if (bytes.length > _maxManifestBytes) return null;
    }
    return utf8.decode(bytes);
  } on Exception {
    return null;
  } finally {
    client.close(force: true);
  }
}

/// Fetches and parses the manifest, trying each address in order until
/// one answers with a valid manifest. Silent on failure: null means
/// "keep what is cached", never an error for the user.
Future<UpdateManifest?> fetchUpdateManifest({
  required String currentVersion,
  ManifestFetcher fetch = _fetchManifestBody,
  List<String> urls = updateManifestUrls,
}) async {
  for (final url in urls) {
    final body = await fetch(Uri.parse(url));
    if (body == null) continue;
    try {
      final manifest = parseUpdateManifest(
        jsonDecode(body),
        currentVersion: currentVersion,
      );
      if (manifest != null) return manifest;
    } on FormatException {
      // Not JSON: try the mirror.
    }
  }
  return null;
}
