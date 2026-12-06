import 'package:flutter/foundation.dart';

import '../app_info.dart';
import '../app_settings.dart';
import 'announcements.dart';
import 'core_controller.dart';

/// Stored announcements only. The app has no in-app update: no update
/// check, download, or install on any platform (owner decision); new
/// versions are installed by hand.
abstract final class Updates {
  static final announcements = ValueNotifier<AnnouncementStore?>(null);

  /// Whether the window is in the tray (announcement panel).
  static bool Function() windowHidden = () => false;

  static void start(
    CoreController core,
    AppSettings settings, {
    List<String> args = const [],
  }) {
    announcements.value ??= AnnouncementStore(settings, version: appVersion);
  }

  @visibleForTesting
  static void reset() {
    announcements.value?.dispose();
    announcements.value = null;
    windowHidden = () => false;
  }

  static void receiveAnnouncements(List<Announcement> items) =>
      announcements.value?.receive(items);
}
