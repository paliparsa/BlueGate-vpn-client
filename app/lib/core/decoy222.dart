import 'dart:ffi' show Abi;
import 'dart:io';

import 'profile_editor.dart';

/// Decoy222 (SNI Spoofing) for eligible license configs.
///
/// The variant is derived inside the app from the original direct
/// Worker/Pages config and is never shown, copied, exported or put in
/// a subscription: only the toggle and the resulting status are
/// visible. The original config stays untouched as the fallback.
const decoy222Address = '188.114.99.0';
const decoy222DialMode = 'Decoy222.auto.chatgpt.com';

const _cloudflareTlsPorts = {443, 2053, 2083, 2087, 2096, 8443};
const _transports = {'tcp', 'ws', 'httpupgrade', 'xhttp', 'grpc'};

bool _validHostname(String value) {
  final host = value.trim().toLowerCase();
  if (host.isEmpty || host.length > 253 || !host.contains('.')) return false;
  if (RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(host)) return false;
  return host
      .split('.')
      .every(
        (label) =>
            label.isNotEmpty &&
            label.length <= 63 &&
            RegExp(r'^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$').hasMatch(label),
      );
}

bool _cloudflareEvidence(ProfileFields f) {
  for (final value in [f.address, f.sni, f.host, f.authority]) {
    final host = value.trim().toLowerCase();
    if (host == 'workers.dev' ||
        host.endsWith('.workers.dev') ||
        host == 'pages.dev' ||
        host.endsWith('.pages.dev')) {
      return true;
    }
  }
  for (final key in ['cloudflare', 'cf', 'decoy222']) {
    final value = f.extra[key]?.trim().toLowerCase();
    if (value == '1' || value == 'true' || value == 'yes') return true;
  }
  return false;
}

/// Whether [link] is a license config Decoy222 can apply to. The
/// caller is responsible for only asking about license configs; the
/// remark/name is never trusted. Custom Cloudflare domains are not
/// marked: from the config alone the app cannot prove they sit
/// behind Cloudflare.
bool decoy222Eligible(String link) {
  final ProfileFields f;
  try {
    f = parseProfileFields(link);
  } on FormatException {
    return false;
  }
  if (f.protocol != 'vless' && f.protocol != 'trojan') return false;
  if (f.security.trim().toLowerCase() != 'tls') return false;
  final transport = f.transport.trim().toLowerCase();
  if (!_transports.contains(transport.isEmpty ? 'tcp' : transport)) {
    return false;
  }
  if (!_cloudflareTlsPorts.contains(f.port)) return false;
  if (f.credential.trim().isEmpty) return false;
  if (!_validHostname(f.sni) && !_validHostname(f.host)) return false;
  return _cloudflareEvidence(f);
}

/// The internal Decoy222 variant of an eligible [link], or null when
/// the config is not eligible. UUID/password, real SNI, Host, Path,
/// port and transport are preserved; conflicting finalMask/fragment
/// and ECH are removed from the variant only.
String? decoy222Variant(String link) {
  if (!decoy222Eligible(link)) return null;
  final f = parseProfileFields(link);
  f.address = decoy222Address;
  f.dialMode = decoy222DialMode;
  f.finalMask = '';
  f.ech = '';
  f.echOutbound = '';
  if (f.alpn.trim().toLowerCase() == 'h3') f.alpn = '';
  const drop = {
    'finalmask',
    'fragment',
    'ech',
    'echoutbound',
    'dialmode',
    'fm',
  };
  f.extra.removeWhere((key, _) => drop.contains(key.trim().toLowerCase()));
  try {
    return buildProfileLink(f);
  } on FormatException {
    return null;
  }
}

enum Decoy222Block {
  none,
  macos,
  kernelTooOld,
  kernelUnknown,
  windowsTooOld,
  windowsArch,
  unsupportedOs,
}

class Decoy222Platform {
  const Decoy222Platform({required this.block, this.warnWindowsAdmin = false});

  final Decoy222Block block;

  /// Windows without Administrator rights still connects through
  /// the TransmitFile fallback, but WinDivert (administrator) is
  /// the reliable method, so the user is warned before connecting.
  final bool warnWindowsAdmin;

  bool get supported => block == Decoy222Block.none;
}

(int, int)? _kernelVersion(String value) {
  final match = RegExp(r'(\d+)\.(\d+)').firstMatch(value);
  if (match == null) return null;
  return (int.parse(match.group(1)!), int.parse(match.group(2)!));
}

/// Pure platform gate, injectable for tests.
Decoy222Platform evaluateDecoy222Platform({
  required String os,
  String kernel = '',
  int? windowsBuild,
  String arch = '',
  bool? isAdmin,
}) {
  switch (os) {
    case 'macos':
      return const Decoy222Platform(block: Decoy222Block.macos);
    case 'android' || 'linux':
      final version = _kernelVersion(kernel);
      if (version == null) {
        return const Decoy222Platform(block: Decoy222Block.kernelUnknown);
      }
      final (major, minor) = version;
      if (major < 4 || (major == 4 && minor < 19)) {
        return const Decoy222Platform(block: Decoy222Block.kernelTooOld);
      }
      return const Decoy222Platform(block: Decoy222Block.none);
    case 'windows':
      final normalizedArch = arch.toLowerCase();
      if (!normalizedArch.contains('x64') &&
          !normalizedArch.contains('amd64')) {
        return const Decoy222Platform(block: Decoy222Block.windowsArch);
      }
      if (windowsBuild == null || windowsBuild < 22000) {
        return const Decoy222Platform(block: Decoy222Block.windowsTooOld);
      }
      return Decoy222Platform(
        block: Decoy222Block.none,
        warnWindowsAdmin: isAdmin != true,
      );
    default:
      return const Decoy222Platform(block: Decoy222Block.unsupportedOs);
  }
}

String _kernelRelease() {
  try {
    return File('/proc/sys/kernel/osrelease').readAsStringSync().trim();
  } on FileSystemException {
    return '';
  }
}

int? _windowsBuild() {
  // operatingSystemVersion looks like:
  // "Windows 11 Pro" 10.0 (Build 22631)
  final match = RegExp(r'Build (\d+)')
      .firstMatch(Platform.operatingSystemVersion);
  if (match != null) return int.parse(match.group(1)!);
  final version = RegExp(r'10\.0\.(\d+)')
      .firstMatch(Platform.operatingSystemVersion);
  return version == null ? null : int.parse(version.group(1)!);
}

/// The current device's Decoy222 capability. Windows Administrator
/// state is not known synchronously, so Windows always carries the
/// recommendation warning until [windowsIsAdmin] resolves it.
Decoy222Platform currentDecoy222Platform() {
  return evaluateDecoy222Platform(
    os: Platform.operatingSystem,
    kernel: _kernelRelease(),
    windowsBuild: Platform.isWindows ? _windowsBuild() : null,
    arch: Abi.current().toString(),
  );
}

bool? _windowsAdminCache;

/// Whether this process runs elevated on Windows (high integrity
/// level), null when it cannot be determined.
Future<bool?> windowsIsAdmin() async {
  if (!Platform.isWindows) return null;
  if (_windowsAdminCache != null) return _windowsAdminCache;
  try {
    final result = await Process.run('whoami.exe', [
      '/groups',
      '/fo',
      'csv',
      '/nh',
    ]).timeout(const Duration(seconds: 5));
    final out = '${result.stdout}';
    // S-1-16-12288 = High Mandatory Level (elevated).
    _windowsAdminCache = out.contains('S-1-16-12288');
    return _windowsAdminCache;
  } on ProcessException {
    return null;
  } on Object {
    return null;
  }
}
