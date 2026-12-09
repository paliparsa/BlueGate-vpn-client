/// The app's version, "major.minor.patch": `version` in pubspec.yaml.
/// Release builds may inject it (--dart-define=APP_VERSION=1.70.0);
/// the default is the pubspec version itself so desktop builds that
/// do not inject it never report 0.0.0 (audit finding 10). A test
/// pins this default to pubspec.yaml on every version bump.
const appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.70.0',
);

/// The public Telegram channel shown in the UI.
const telegramChannelUrl = 'https://t.me/blluegate';
