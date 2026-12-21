import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/android_core.dart';
import '../core/core_api.dart';
import '../core/license.dart';
import '../core/models.dart';
import '../core/ports.dart';
import '../core/remote_flags.dart';
import '../l10n/app_localizations.dart';
import '../platform.dart';
import 'country_names.dart';
import 'design.dart';
import 'format.dart';
import 'logo_data.dart';
import 'local_country_names.dart';

/// Where a Firefox Account is made: Mozilla's site.
const firefoxAccountSignUpUrl = 'https://accounts.firefox.com/';

/// Where an account made with Google or Apple sign-in gets a password.
const firefoxAccountSetPasswordUrl =
    'https://accounts.firefox.com/reset_password/';

/// The program's logo (embedded base64, logo_data.dart, made by
/// tool/app_icons.py from tool/logo.b64), [size] logical pixels square.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size});

  final double size;

  static final _bytes = base64Decode(blueGateLogoBase64);

  @override
  Widget build(BuildContext context) => Image.memory(
    _bytes,
    width: size,
    height: size,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}

/// Status colors that read in both themes: green and red only for
/// status, neutral gray for everything else. Download and upload are
/// told apart by their labels and arrow icons, not by hue: download is
/// the stronger neutral, upload the lighter one, both readable on
/// white and on pure black. WARP marks are neutral too.
const warpOrange = BgColors.gray500;

const downloadColor = BgColors.gray500;
const uploadColor = BgColors.gray400;

abstract final class StatusColors {
  static const good = BgColors.statusGreen;
  static const busy = BgColors.gray500;
  static const bad = BgColors.statusRed;
  static const idle = BgColors.gray500;
}

/// How the app presents the engine state.
class PhaseLook {
  const PhaseLook(this.label, this.color, this.hint);

  final String label;
  final Color color;

  /// What the state means for states that need it, in the user's words
  /// where the core gives a code ([stateText]); empty otherwise.
  final String hint;

  static PhaseLook of(AppLocalizations l, CoreStatus s) {
    if (s.connectPending) {
      return PhaseLook(l.stateConnecting, StatusColors.busy, '');
    }
    if (s.connectFailure.isNotEmpty) {
      return PhaseLook(l.stateOff, StatusColors.idle, '');
    }
    final message = stateText(l, s.state);
    return switch (s.state.phase) {
      // Connected in either mode on the computer (Proxy or System proxy).
      // Asleep (no traffic yet, or idle) still counts as connected: the
      // proxy wakes on the first connection.
      Phase.running => PhaseLook(l.stateConnected, StatusColors.good, ''),
      Phase.starting => PhaseLook(l.stateConnecting, StatusColors.busy, ''),
      // The core's own words name its web dashboard; the app has a page.
      Phase.waiting when s.totalAccounts == 0 => PhaseLook(
        l.stateWaiting,
        StatusColors.busy,
        l.waitingForAccount,
      ),
      // No enabled account, but some exist: they are all turned off.
      Phase.waiting when s.state.code == StateCode.noAccounts => PhaseLook(
        l.stateWaiting,
        StatusColors.busy,
        l.waitingForEnabledAccount,
      ),
      Phase.waiting => PhaseLook(l.stateWaiting, StatusColors.busy, message),
      Phase.error when s.state.proxyPortInUse => PhaseLook(
        l.stateError,
        StatusColors.bad,
        l.proxyPortInUse('${portOf(s.state.address) ?? s.state.address}'),
      ),
      Phase.error => PhaseLook(l.stateError, StatusColors.bad, message),
      // Turned off on the phone.
      Phase.off => PhaseLook(l.stateOff, StatusColors.idle, ''),
      _ => PhaseLook(l.stateUnknown, StatusColors.idle, message),
    };
  }
}

/// The engine state in the user's words, by its code; the core's own
/// English for a state without one, or with a code this app does not know.
String stateText(AppLocalizations l, EngineState s) => switch (s.code) {
  StateCode.waitingForNetwork => l.waitingForNetwork,
  StateCode.noAccounts => l.waitingForAccount,
  StateCode.noUsableAccount => l.failNoAccount,
  StateCode.startFailed when portOf(s.address) != null => l.proxyStartFailed(
    '${portOf(s.address)}',
  ),
  _ => s.message,
};

/// The capsule kind for a core status: green connected, red error or
/// disconnected, gray while busy or unknown.
BgStatusKind statusKindOf(CoreStatus? s) => switch (s) {
  null => BgStatusKind.idle,
  final s when s.connectPending => BgStatusKind.busy,
  final s when s.connectFailure.isNotEmpty => BgStatusKind.error,
  final s => switch (s.state.phase) {
    Phase.running => BgStatusKind.connected,
    Phase.starting || Phase.waiting => BgStatusKind.busy,
    Phase.error || Phase.off => BgStatusKind.error,
    Phase.unknown => BgStatusKind.idle,
  },
};

/// Whether the home page still says "Connecting": the connect is pending,
/// or the proxy runs but no passing test has confirmed it yet. The phone
/// layout on a computer (which can switch the system proxy) does not wait
/// for the test, matching _PhoneHome.
bool confirmingOf(
  CoreStatus s,
  ConnectionTest? test, {
  required bool phoneLayout,
}) =>
    s.connectPending ||
    (s.proxyOn &&
        s.state.phase == Phase.running &&
        !(phoneLayout && s.systemProxySupported) &&
        !s.confirmedBy(test));

/// The shell status capsule's label and kind, worded exactly as the home
/// page's headline so the two never disagree while a connection is still
/// being confirmed. In BlueGate mode the Xray engine's own state speaks
/// ([xrayOn]/[xrayConnecting]); the Mozilla core status would still say
/// "off" over a live BlueGate connection.
({String label, BgStatusKind kind}) statusCapsuleOf(
  AppLocalizations l,
  CoreStatus? s,
  ConnectionTest? test, {
  required bool phoneLayout,
  bool xrayMode = false,
  bool xrayOn = false,
  bool xrayConnecting = false,
  bool xrayDisconnecting = false,
}) {
  if (xrayMode) {
    if (xrayDisconnecting) {
      return (label: l.stateDisconnecting, kind: BgStatusKind.busy);
    }
    if (xrayConnecting) {
      return (label: l.stateConnecting, kind: BgStatusKind.busy);
    }
    return xrayOn
        ? (label: l.stateConnected, kind: BgStatusKind.connected)
        : (label: l.stateOff, kind: BgStatusKind.error);
  }
  if (s == null) return (label: l.stateUnknown, kind: BgStatusKind.idle);
  if (confirmingOf(s, test, phoneLayout: phoneLayout)) {
    return (label: l.stateConnecting, kind: BgStatusKind.busy);
  }
  return (label: PhaseLook.of(l, s).label, kind: statusKindOf(s));
}

/// Words a [CoreUnavailable] for people.
String describeProblem(AppLocalizations l, CoreUnavailable e) =>
    switch (e.problem) {
      CoreProblem.starting => l.startingCore,
      CoreProblem.notAnswering => l.errNotAnswering,
      CoreProblem.refused => l.errRefused,
      CoreProblem.portInUse => l.errPortInUse(
        '${portOf(e.detail) ?? e.detail}',
      ),
      CoreProblem.noCore => l.errNoCore(e.detail),
      CoreProblem.exited => l.errCoreExited(e.detail),
    };

/// The color of a real delay: green when quick, gray when slow, red when
/// very slow.
Color delayColor(int ms) => ms < delayGoodMs
    ? StatusColors.good
    : ms < 1000
    ? StatusColors.busy
    : StatusColors.bad;

/// Mozilla lists its recommended location as a country of its own, code
/// REC (named "Recomended Location").
bool isRecommendedPlace(String code) => code.toUpperCase() == 'REC';

/// Cloudflare's cloud, its own logo, which stands for WARP.
class CloudflareLogo extends StatelessWidget {
  const CloudflareLogo({super.key, this.height});

  final double? height;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/brand/cloudflare.svg',
    height: height,
    fit: BoxFit.contain,
  );
}

/// The flag code of WARP alone, which has no country until a test.
const warpPlace = 'WARP';

/// A location's name for people: the recommended location in the user's
/// language, otherwise the country's name ([countryName]).
String locationName(AppLocalizations l, String code, String name) =>
    isRecommendedPlace(code)
    ? l.recommendedLocation
    : countryName(l, code, name);

/// The phone home's colors: pure black and the state's light.
abstract final class Midnight {
  static const top = BgColors.gray950;
  static const bottom = BgColors.black;
  static const connected = BgColors.statusGreen;
  static const busy = BgColors.gray400;
  static const error = BgColors.statusRed;
  static const idle = BgColors.gray400;
  static const muted = BgColors.gray400;
}

/// A dark theme for the phone's home and its navigation bar, with the
/// app's fonts.
ThemeData midnightTheme(ThemeData base) {
  final scheme = BgTheme.darkScheme.copyWith(
    surface: Midnight.bottom,
    surfaceContainer: Midnight.bottom,
    onSurface: BgColors.white,
    onSurfaceVariant: Midnight.muted,
    secondaryContainer: BgColors.white.withValues(alpha: 0.10),
    onSecondaryContainer: BgColors.white,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: base.textTheme.bodyMedium?.fontFamily,
    navigationBarTheme: base.navigationBarTheme.copyWith(
      // Pure black under the dark home page, white selected pill with a
      // black icon, neutral gray for the unselected tab.
      backgroundColor: Midnight.bottom,
      surfaceTintColor: Colors.transparent,
      indicatorColor: BgColors.white,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? BgColors.black
              : Midnight.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: base.textTheme.bodyMedium?.fontFamily,
          fontSize: 13,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? BgColors.white
              : Midnight.muted,
        ),
      ),
    ),
  );
}

/// A country's name in the app's language; in English (and for a country
/// without a translation) the server list's name [name], else the English
/// name of its code, else the code. A [name] that is only the code (the core
/// sends the code when the server list does not name the country) counts as
/// no name.
String countryName(AppLocalizations l, String code, [String name = '']) {
  final upper = code.toUpperCase();
  final local = localCountryNames[l.localeName]?[upper];
  if (local != null) return local;
  final named = name.isNotEmpty && name.toUpperCase() != upper;
  return named ? name : countryNames[upper] ?? code;
}

/// A key that sorts names the way people of [language] expect, which
/// String.compareTo (code units) does not: accented Latin letters next to
/// their base letter; the Persian letters پ چ ژ ک گ in their place in the
/// alphabet rather than after the Arabic ones; in Arabic, alif with or
/// without hamza as one letter, and ه before و.
String nameSortKey(String language, String name) {
  final lower = name.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final i = switch (language) {
      'fa' => _persianOrder.indexOf(ch),
      'ar' => _arabicOrder.indexWhere((letter) => letter.contains(ch)),
      _ => -1,
    };
    // Letters in alphabet order from U+0E00, past every Latin letter.
    out.write(i >= 0 ? String.fromCharCode(0x0E00 + i) : _latinBase[ch] ?? ch);
  }
  return out.toString();
}

const _persianOrder = 'آاأإبپتثجچحخدذرزژسشصضطظعغفقکكگلمنوؤهةیيئ';

/// The Arabic alphabet; the forms in one entry sort as one letter.
const _arabicOrder = [
  'اأإآ', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش', 'ص', //
  'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'هة', 'وؤ', 'يىئ',
];

/// Accented Latin letters by their base letter, for sorting.
const _latinBase = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ă': 'a', //
  'ạ': 'a', 'ả': 'a', 'ấ': 'a', 'ầ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a', //
  'ắ': 'a', 'ằ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a', 'ç': 'c', 'đ': 'd', //
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ẹ': 'e', 'ẻ': 'e', 'ẽ': 'e', //
  'ế': 'e', 'ề': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e', 'ə': 'e', 'ğ': 'g', //
  // The dot Dart's toLowerCase leaves after the i of Turkish İ.
  '̇': '',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ı': 'i', 'ỉ': 'i', //
  'ĩ': 'i', 'ị': 'i', 'ñ': 'n', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', //
  'ö': 'o', 'ő': 'o', 'ø': 'o', 'ơ': 'o', 'ọ': 'o', 'ỏ': 'o', 'ố': 'o', //
  'ồ': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o', 'ớ': 'o', 'ờ': 'o', 'ở': 'o', //
  'ỡ': 'o', 'ợ': 'o', 'ş': 's', 'š': 's', 'ù': 'u', 'ú': 'u', 'û': 'u', //
  'ü': 'u', 'ű': 'u', 'ư': 'u', 'ụ': 'u', 'ủ': 'u', 'ũ': 'u', 'ứ': 'u', //
  'ừ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u', 'ý': 'y', 'ỳ': 'y', 'ỷ': 'y', //
  'ỹ': 'y', 'ỵ': 'y', 'ž': 'z',
};

/// Why connecting fails, in the user's words, and the core's own text for
/// the details: from the newer of the last failed wake and the last failed
/// test. Only a network failure (or an unknown one) asks to check the
/// internet.
({String text, String detail, String code}) failureText(
  AppLocalizations l,
  ProxyInfo? proxy,
  ConnectionTest? test,
) {
  final failed = test != null && !test.ok ? test : null;
  var code = '';
  var detail = '';
  if (proxy != null &&
      proxy.wakeError.isNotEmpty &&
      (failed?.at == null ||
          (proxy.wakeFailedAt?.isAfter(failed!.at!) ?? false))) {
    (code, detail) = (proxy.wakeErrorCode, proxy.wakeError);
  } else if (failed != null) {
    (code, detail) = (failed.errorCode, failed.error);
  }
  return (text: failureCodeText(l, code), detail: detail, code: code);
}

/// What a [Failure] code means, in the user's words.
String failureCodeText(AppLocalizations l, String code) {
  return switch (code) {
    Failure.noNetwork => l.failNoInternet,
    Failure.unreachable => l.failUnreachable,
    Failure.upstreamProxy => l.failUpstreamProxy,
    Failure.warp => l.failWarp,
    Failure.insideVpn => l.failInsideVpn,
    Failure.refused => l.failRefused,
    Failure.locationRefused => l.failLocationRefused,
    Failure.signIn => l.failSignIn,
    Failure.quota => l.failQuota,
    Failure.notEntitled => l.failNotEntitled,
    Failure.region => l.failRegion,
    Failure.server => l.failServer,
    Failure.noAccount => l.failNoAccount,
    Failure.testSite => l.failTestSite,
    // The core's own words only on a long press (detail).
    Failure.other => l.failOther,
    _ => l.connectRetrying,
  };
}

/// The soft warning when the public IP is in another country than the
/// chosen one, with both countries named; null without a mismatch, and
/// always for the recommended location and the fastest one, which choose
/// no country.
String? exitMismatchText(AppLocalizations l, CoreStatus status) {
  final m = status.exitMismatch;
  final selection = status.selection.trim().toLowerCase();
  if (m == null ||
      selection.isEmpty ||
      selection == 'fastest' ||
      isRecommendedPlace(selection)) {
    return null;
  }
  return l.exitMismatch(
    countryName(l, m.exitCountryCode, m.exitCountryName),
    countryName(l, m.chosenCountryCode, m.chosenCountryName),
  );
}

/// Whether [code] says Mozilla refused the location the user chose, which
/// the home answers with a button to the recommended location.
bool isLocationRefused(String code) => code == Failure.locationRefused;

/// Where the phone's traffic goes, for its home page.
class HomePlace {
  const HomePlace(this.flag, this.name, this.caption, {this.auto = false});

  /// A country code for the flag ('REC' for the recommended location).
  final String flag;
  final String name;

  /// The line above the name: how the location is chosen, or what it is.
  final String caption;

  /// Chosen by the app (recommended or fastest): the caption says so.
  final bool auto;
}

/// The phone home's location. While connected: the country the traffic
/// leaves from (for the recommended location, the exit's country), under
/// how it was chosen; otherwise the chosen location.
HomePlace homeLocation(
  AppLocalizations l,
  CoreStatus status, {
  required bool connected,
}) {
  final proxy = status.proxy;
  final exit = status.exit;
  // Through WARP alone no location is chosen: where WARP leaves, once a
  // test found it.
  if (status.warpOnly) {
    if (connected && exit != null && exit.countryCode.length == 2) {
      return HomePlace(
        exit.countryCode,
        countryName(l, exit.countryCode, exit.countryName),
        l.warp,
      );
    }
    return HomePlace(warpPlace, l.warp, l.homeLocation);
  }
  final selection = status.selection.toLowerCase();
  final auto = switch (selection) {
    '' => l.recommendedLocation,
    'fastest' => l.modeFastest,
    _ => null,
  };
  if (connected && proxy != null) {
    final (code, name) = !isRecommendedPlace(proxy.countryCode)
        ? (proxy.countryCode, proxy.countryName)
        : exit != null && exit.countryCode.length == 2
        ? (exit.countryCode, exit.countryName)
        : ('', '');
    if (code.isNotEmpty) {
      return HomePlace(
        code,
        countryName(l, code, name),
        auto ?? l.connectedTo,
        auto: auto != null,
      );
    }
  }
  if (auto != null) return HomePlace('REC', auto, l.homeLocation);
  return HomePlace(
    status.selection.toUpperCase(),
    countryName(l, status.selection, status.selectionName),
    l.homeLocation,
  );
}

/// The notes the home pages show: not the ports Mozilla refuses, which
/// apps (every app, in the phone's VPN) try before falling back to 443;
/// the logs keep those.
List<Notice> homeNotices(List<Notice> notices) => [
  for (final n in notices)
    if (n.kind != 'port') n,
];

/// A country's flag, 4:3 with rounded corners; a star for the recommended
/// location, and the code in a small box when there is no flag for it.
class CountryFlag extends StatelessWidget {
  const CountryFlag({super.key, required this.code, this.width = 28});

  final String code;
  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final height = width * 3 / 4;
    final fallback = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      color: scheme.secondaryContainer,
      child: Text(
        code.toUpperCase(),
        style: TextStyle(
          fontSize: height * 0.45,
          fontWeight: FontWeight.w700,
          color: scheme.onSecondaryContainer,
        ),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
          width: 0.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: code == warpPlace
          // WARP: Cloudflare's cloud on white, a tile like a flag's.
          ? Container(
              width: width,
              height: height,
              alignment: Alignment.center,
              color: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: width * 0.12),
              child: const CloudflareLogo(),
            )
          : isRecommendedPlace(code)
          ? Container(
              width: width,
              height: height,
              alignment: Alignment.center,
              color: scheme.primaryContainer,
              child: Icon(
                Icons.auto_awesome_rounded,
                size: height * 0.7,
                color: scheme.onPrimaryContainer,
              ),
            )
          : code.length != 2
          ? fallback
          : bundledFlags.contains(code.toLowerCase())
          ? SvgPicture.asset(
              'assets/flags/${code.toLowerCase()}.svg',
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            )
          // Not carried: from the core, the code until it arrives.
          : FutureBuilder(
              future: RemoteFlags.load(code.toLowerCase()),
              builder: (context, snapshot) => switch (snapshot.data) {
                final svg? => SvgPicture.memory(
                  svg,
                  width: width,
                  height: height,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                ),
                null => fallback,
              },
            ),
    );
  }
}

/// The name of a routing region (`routing.region`) in the UI language.
String regionName(AppLocalizations l, String code) => switch (code) {
  'ir' => l.regionIr,
  'cn' => l.regionCn,
  'ru' => l.regionRu,
  'af' => l.regionAf,
  'tr' => l.regionTr,
  'id' => l.regionId,
  'br' => l.regionBr,
  _ => l.regionNone,
};

/// The languages, each in its own words.
const languageNames = {
  'en': 'English',
  'fa': 'فارسی',
  'ar': 'العربية',
  'zh': '简体中文',
  'zh_Hant': '繁體中文',
  'ru': 'Русский',
  'es': 'Español',
  'pt': 'Português (Brasil)',
  'tr': 'Türkçe',
  'fr': 'Français',
  'hu': 'Magyar',
  'id': 'Bahasa Indonesia',
  'az': 'Azərbaycan dili',
  'vi': 'Tiếng Việt',
  'bn': 'বাংলা',
};

/// The flag shown beside each language in the language menus: the country
/// most of its speakers live in (Brazil for the app's Brazilian
/// Portuguese, Taiwan for Traditional Chinese).
const languageFlags = {
  'en': 'us',
  'fa': 'ir',
  'ar': 'sa',
  'zh': 'cn',
  'zh_Hant': 'tw',
  'ru': 'ru',
  'es': 'es',
  'pt': 'br',
  'tr': 'tr',
  'fr': 'fr',
  'hu': 'hu',
  'id': 'id',
  'az': 'az',
  'vi': 'vn',
  'bn': 'bd',
};

/// A language's name in its own words and font, after its flag.
class LanguageLabel extends StatelessWidget {
  const LanguageLabel(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CountryFlag(code: languageFlags[code] ?? '', width: 24),
      const SizedBox(width: 12),
      Flexible(
        child: Text(
          languageNames[code]!,
          style: languageStyle(code),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}

/// Bundled UI fonts for English and the Arabic script; other languages
/// keep the platform typography and its script-specific fallbacks.
String? languageFont(String code) => switch (code) {
  'en' => 'Inter',
  'fa' || 'ar' => 'Vazirmatn',
  _ => null,
};

/// A title or label in its own language's font.
TextStyle? languageStyle(String code) => switch (languageFont(code)) {
  final font? => TextStyle(fontFamily: font),
  null => null,
};

/// The margin around a page: narrower on a phone.
EdgeInsets pagePadding(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 600
    ? const EdgeInsets.fromLTRB(16, 16, 16, 20)
    : const EdgeInsets.fromLTRB(28, 24, 28, 28);

/// Marks a page opened with its own top bar (Android), which names it.
class OwnTopBar extends InheritedWidget {
  const OwnTopBar({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OwnTopBar>() != null;

  @override
  bool updateShouldNotify(OwnTopBar oldWidget) => false;
}

/// A page's title; nothing when the page has its own top bar.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => OwnTopBar.of(context)
      ? const SizedBox.shrink()
      : Text(
          text,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        );
}

/// A titled card section.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.title,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.all(20),
  });

  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  if (icon != null) ...[
                    BgIconTile(icon!, size: 32),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      title!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// The color of a quota by the share used, as the web dashboard shows it:
/// amber from 10 points before the account-switch threshold, red from the
/// threshold (where another account takes over, or, with none left, the
/// last share is being used). Without a threshold, the core's default.
Color quotaColor(double usedPercent, double thresholdPercent) {
  final threshold = thresholdPercent > 0 ? thresholdPercent : 95.0;
  return usedPercent >= threshold
      ? StatusColors.bad
      : usedPercent >= threshold - 10
      ? StatusColors.busy
      : StatusColors.good;
}

/// A usage bar with the account-switch threshold marked.
class QuotaBar extends StatelessWidget {
  const QuotaBar({
    super.key,
    required this.percent,
    this.threshold = 0,
    this.unlimited = false,
  });

  final double percent;
  final double threshold;

  /// An account with no limit: the bar is full and in the accent colour, and
  /// the threshold marker is left off, since there is nothing to run out of.
  final bool unlimited;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final value = unlimited ? 1.0 : (percent / 100).clamp(0.0, 1.0);
    // Neutral black/white; red only at the switch threshold (or the
    // core's default), where the account is effectively out.
    final limit = threshold > 0 ? threshold : 95.0;
    final color = !unlimited && percent >= limit
        ? BgColors.statusRed
        : scheme.primary;
    return SizedBox(
      height: 8,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value,
                  color: color,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
            ),
            if (!unlimited && threshold > 0 && threshold < 100)
              PositionedDirectional(
                start: box.maxWidth * threshold / 100 - 1,
                top: -3,
                bottom: -3,
                child: Tooltip(
                  message: AppLocalizations.of(context)
                      .switchAt(threshold.round()),
                  child: Container(width: 2, color: scheme.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A small rounded label.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color, this.icon});

  final String text;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        border: Border.all(color: c.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(BgRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: c),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: c, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// The one localized text for a shop license error, shared by
/// every surface. Upgrade demands say plainly that this build is
/// too old and must be updated from the original source; there is
/// deliberately no update button, link or banner anywhere.
String licenseErrorText(
  AppLocalizations l,
  LicenseErrorKind? kind, {
  String? minAppVersion,
}) => switch (kind) {
  LicenseErrorKind.invalidCode => l.licenseErrInvalid,
  LicenseErrorKind.revoked => l.licenseErrRevoked,
  LicenseErrorKind.expired => l.licenseErrExpired,
  LicenseErrorKind.depleted => l.licenseErrDepleted,
  LicenseErrorKind.disabled => l.licenseErrDisabled,
  LicenseErrorKind.deviceLimit => l.licenseErrDeviceLimit,
  LicenseErrorKind.rateLimited => l.licenseErrRate,
  LicenseErrorKind.upstream => l.licenseErrUpstream,
  LicenseErrorKind.busy => l.licenseErrBusy,
  LicenseErrorKind.unauthorized => l.licenseErrUnauthorized,
  LicenseErrorKind.network => l.licenseErrNetwork,
  LicenseErrorKind.server => l.licenseErrServer,
  LicenseErrorKind.trialUsed => l.loginTrialUsed,
  LicenseErrorKind.trialDisabled => l.loginTrialDisabled,
  LicenseErrorKind.blocked => l.licenseErrUnknown,
  LicenseErrorKind.rejected => l.loginRejected,
  LicenseErrorKind.upgradeRequired =>
    minAppVersion != null && minAppVersion.isNotEmpty
        ? l.licenseErrUpgradeRequiredMin(minAppVersion)
        : l.licenseErrUpgradeRequired,
  _ => l.licenseErrUnknown,
};

/// Runs [action] and shows its error, if any, in a snack bar.
Future<bool> runShowingErrors(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } on CoreApiException catch (e) {
    if (context.mounted) showError(context, e.message);
  } on CoreUnavailable catch (e) {
    if (context.mounted) {
      showError(context, describeProblem(AppLocalizations.of(context), e));
    }
  } on EntitlementLockedException catch (e) {
    if (context.mounted) {
      final l = AppLocalizations.of(context);
      showError(
        context,
        e.licenseError == LicenseErrorKind.upgradeRequired
            ? licenseErrorText(
                l,
                e.licenseError,
                minAppVersion: e.minAppVersion,
              )
            : l.lockedHint,
      );
    }
  } on LicenseException catch (e) {
    if (context.mounted) {
      showError(
        context,
        licenseErrorText(
          AppLocalizations.of(context),
          e.kind,
          minAppVersion: e.minAppVersion,
        ),
      );
    }
  } on VpnNotAllowed {
    if (context.mounted) {
      showError(context, AppLocalizations.of(context).vpnNotAllowed);
    }
  }
  return false;
}

void showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        width: 520,
      ),
    );
}

/// An on/off choice in a "⋮" menu, as narrow as its name: a check box
/// that shows the state, then the name (CheckedPopupMenuItem keeps a
/// check's room even when off, which leaves the menu wide and empty).
PopupMenuItem<void> checkMenuItem({
  required String label,
  required bool checked,
  required VoidCallback onTap,
}) => PopupMenuItem<void>(
  onTap: onTap,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        checked
            ? Icons.check_box_rounded
            : Icons.check_box_outline_blank_rounded,
        size: 22,
      ),
      const SizedBox(width: 12),
      Flexible(child: Text(label)),
    ],
  ),
);

/// A small on/off switch with its name beside it, for a page's toolbar
/// (auto-scroll in the logs); the name toggles it too.
class LabeledSwitch extends StatelessWidget {
  const LabeledSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: () => onChanged(!value),
    child: Padding(
      padding: const EdgeInsetsDirectional.only(start: 8, end: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // A narrow phone, or a long name: the name gives way.
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 4),
          Transform.scale(
            scale: 0.75,
            child: Switch(value: value, onChanged: onChanged),
          ),
        ],
      ),
    ),
  );
}

/// Opens the web page [url]; on a device without a browser (a TV), says
/// to open it on a phone or a computer, with the address to read. Not for
/// the dashboard's link, which holds a sign-in and works on this device
/// only.
Future<void> openLink(BuildContext context, String url) async {
  if (await openUrl(url) || !context.mounted) return;
  await showLink(context, url);
}

/// Shows a readable address when no system handler can open it.
Future<void> showLink(BuildContext context, String url) async {
  final l = AppLocalizations.of(context);
  final theme = Theme.of(context);
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.noBrowserTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.noBrowserText),
          const SizedBox(height: 12),
          SelectableText(
            ltr(url),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.close),
        ),
      ],
    ),
  );
}

/// No account yet: a large notice, with Add account where the page has no
/// such button of its own ([onAdd]).
class NoAccountsPanel extends StatelessWidget {
  const NoAccountsPanel({super.key, this.onAdd});

  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Panel(
      // Across the whole panel, so its middle is the panel's.
      child: SizedBox(
        width: double.infinity,
        child: BgEmptyState(
          icon: Icons.group_add_outlined,
          title: l.noAccounts,
          subtitle: l.noAccountsHint,
          actionLabel: onAdd == null ? null : l.addAccount,
          onAction: onAdd,
        ),
      ),
    );
  }
}
