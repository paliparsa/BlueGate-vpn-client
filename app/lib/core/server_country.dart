import 'dart:convert';
import 'dart:io';

import 'profile_editor.dart' show sha256Hex;

/// Which country the selected server is in, for the home flag
/// (package 4, v1.46.0). Three sources, in order:
///
/// 1. The flag emoji in the config's remark — shop configs carry
///    one (🇳🇴 …), so license configs get their flag with no
///    network call and no address leaving the device.
/// 2. The exit country measured earlier, cached by the
///    store under a hash of the server host.
/// 3. For the user's own profiles only, resolving the host and
///    asking a GeoIP service about that IP. License server
///    addresses are never sent anywhere: they stay masked in the
///    UI and unshared outside it.
///
/// Unknown stays unknown: no flag is shown rather than a wrong one.

/// A two-letter country code worth showing, or null. GeoIP and
/// trace answers like XX/T1 (unknown / Tor) are not countries.
String? validCountryCode(String? raw) {
  final code = (raw ?? '').trim().toUpperCase();
  if (!RegExp(r'^[A-Z]{2}$').hasMatch(code)) return null;
  if (code == 'XX' || code == 'T1' || code == 'A1' || code == 'A2') {
    return null;
  }
  return code;
}

/// The country of the first flag emoji in [name], as an ISO code.
String? countryFromFlagEmoji(String name) {
  final runes = name.runes.toList();
  for (var i = 0; i + 1 < runes.length; i++) {
    final a = runes[i], b = runes[i + 1];
    if (a >= 0x1F1E6 && a <= 0x1F1FF && b >= 0x1F1E6 && b <= 0x1F1FF) {
      final code = String.fromCharCodes([
        0x41 + a - 0x1F1E6,
        0x41 + b - 0x1F1E6,
      ]);
      return validCountryCode(code);
    }
  }
  return null;
}

/// The host part of a profile's `server` (host:port, [v6]:port).
String serverHostOf(String server) {
  var host = server.trim();
  if (host.startsWith('[')) {
    final end = host.indexOf(']');
    if (end > 0) return host.substring(1, end);
  }
  final colon = host.lastIndexOf(':');
  if (colon > 0 && !host.substring(colon + 1).contains(':')) {
    host = host.substring(0, colon);
  }
  return host;
}

/// The cache key for a server's country: a hash, so a license
/// server's address is not written to the readable settings file.
String serverCountryKey(String server) =>
    sha256Hex(utf8.encode(serverHostOf(server).toLowerCase()));

/// Resolves [host] and asks a GeoIP service which country its IP
/// is in. Only ever called for the user's own profiles. Any
/// failure — DNS, network, a non-country answer — is null.
Future<String?> lookupServerCountry(
  String host, {
  Future<List<InternetAddress>> Function(String host)? resolve,
  Future<String?> Function(String ip)? fetchCountry,
}) async {
  try {
    final direct = InternetAddress.tryParse(host);
    final ip =
        direct?.address ??
        (await (resolve ?? InternetAddress.lookup)(host)).firstOrNull?.address;
    if (ip == null || ip.isEmpty) return null;
    if (!isPublicInternetAddress(ip)) return null;
    final answer = await (fetchCountry ?? _fetchCountry)(ip);
    return validCountryCode(answer);
  } on Exception {
    return null;
  }
}

Future<String?> _fetchCountry(String ip) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final request = await client
        .getUrl(Uri.https('ipapi.co', '/$ip/country/'))
        .timeout(const Duration(seconds: 6));
    request.headers.set(HttpHeaders.userAgentHeader, 'BlueGate VPN');
    final response = await request.close().timeout(const Duration(seconds: 6));
    if (response.statusCode != 200) return null;
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 6));
    return body;
  } finally {
    client.close(force: true);
  }
}

/// True only for a globally routable IP literal. Used before any
/// outbound request derived from imported profile/subscription data.
bool isPublicInternetAddress(String raw) {
  final ip = InternetAddress.tryParse(raw.trim());
  if (ip == null || ip.isLoopback || ip.isLinkLocal || ip.isMulticast) {
    return false;
  }
  final b = ip.rawAddress;
  if (ip.type == InternetAddressType.IPv4) {
    return !(b[0] == 0 ||
        b[0] == 10 ||
        b[0] == 127 ||
        (b[0] == 100 && b[1] >= 64 && b[1] <= 127) ||
        (b[0] == 169 && b[1] == 254) ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 0) ||
        (b[0] == 192 && b[1] == 168) ||
        (b[0] == 198 && (b[1] == 18 || b[1] == 19)) ||
        b[0] >= 240);
  }
  final first = b[0], second = b[1];
  return !(b.every((x) => x == 0) ||
      (first & 0xfe) == 0xfc ||
      (first == 0xfe && (second & 0xc0) == 0x80) ||
      first == 0xff);
}
