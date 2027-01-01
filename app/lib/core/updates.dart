import 'dart:async';

import 'package:flutter/foundation.dart';

import '../app_info.dart';
import '../app_settings.dart';
import '../update_manifest.dart';
import 'announcements.dart';
import 'core_controller.dart';

/// Announcements and the latest-version notice, fetched from the
/// public update manifest at most once a day. Notification only: the
/// app has no in-app update — no download or install on any platform
/// (owner decision); the notice opens the release page and new
/// versions are installed by hand. The fetch never blocks startup and
/// fails silently, keeping the cached announcements.
abstract final class Updates {
  static final announcements = ValueNotifier<AnnouncementStore?>(null);

  /// Whether the window is in the tray (announcement panel).
  static bool Function() windowHidden = () => false;

  static bool _fetching = false;

  static void start(
    CoreController core,
    AppSettings settings, {
    List<String> args = const [],
  }) {
    announcements.value ??= AnnouncementStore(settings, version: appVersion);
    unawaited(_fetchManifest(settings));
  }

  static Future<void> _fetchManifest(AppSettings settings) async {
    if (_fetching) return;
    final now = DateTime.now();
    if (!updateManifestDue(settings.announcementFetchedAt, now)) return;
    _fetching = true;
    // Stamp the attempt first, so a failed fetch (offline start) is
    // not retried on every launch; the next try is a day later.
    settings.update(announcementFetchedAt: now);
    try {
      final manifest = await fetchUpdateManifest(currentVersion: appVersion);
      if (manifest != null) receiveAnnouncements(manifest.announcements);
    } finally {
      _fetching = false;
    }
  }

  @visibleForTesting
  static void reset() {
    announcements.value?.dispose();
    announcements.value = null;
    windowHidden = () => false;
    _fetching = false;
  }

  static void receiveAnnouncements(List<Announcement> items) =>
      announcements.value?.receive(items);
}
