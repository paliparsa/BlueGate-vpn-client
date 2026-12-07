/// One profile's config health test (Patt-feature package 5):
/// exit IP/country, download/upload speed, and UDP reachability,
/// measured through a throwaway Xray instance. Data use is bounded:
/// at most [healthDownloadBytes] down and [healthUploadBytes] up
/// per profile, stated to the user before the test starts.
const healthDownloadBytes = 10000000;
const healthUploadBytes = 5000000;

class ConfigHealth {
  const ConfigHealth({
    required this.ok,
    this.ip = '',
    this.country = '',
    this.downloadBps = 0,
    this.uploadBps = 0,
    this.downloadBytes = 0,
    this.uploadBytes = 0,
    this.udpOk = false,
    this.udpMs = 0,
    this.error = '',
  });

  /// The profile carried the exit-IP probe. False = broken config.
  final bool ok;
  final String ip;
  final String country;
  final int downloadBps;
  final int uploadBps;
  final int downloadBytes;
  final int uploadBytes;
  final bool udpOk;
  final int udpMs;
  final String error;

  static ConfigHealth fromJson(Object? raw) {
    if (raw is! Map) return const ConfigHealth(ok: false);
    int num_(String key) => switch (raw[key]) {
      final num v => v.toInt(),
      _ => 0,
    };
    String str(String key) => raw[key] is String ? raw[key] as String : '';
    return ConfigHealth(
      ok: raw['ok'] == true,
      ip: str('ip'),
      country: str('country'),
      downloadBps: num_('download_bps'),
      uploadBps: num_('upload_bps'),
      downloadBytes: num_('download_bytes'),
      uploadBytes: num_('upload_bytes'),
      udpOk: raw['udp_ok'] == true,
      udpMs: num_('udp_ms'),
      error: str('error'),
    );
  }
}

/// "12.4 Mbps" / "830 kbps" for a bits-per-second rate.
String formatBps(int bps) {
  if (bps <= 0) return '—';
  if (bps >= 1000000) return '${(bps / 1000000).toStringAsFixed(1)} Mbps';
  return '${(bps / 1000).round()} kbps';
}
