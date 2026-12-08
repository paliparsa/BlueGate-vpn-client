import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';

/// Encryption at rest for the BlueGate license section (package 7).
///
/// The license token/configs are sealed with AES-256-GCM under a random
/// 256-bit data key. Only the wrapped data key is written beside the
/// ciphertext; wrapping is platform-backed:
/// - Android: an AES key in Android Keystore (MainActivity channel).
/// - Windows: DPAPI for the current user (desktop bridge channel).
/// - macOS: the data key itself in the login Keychain (desktop bridge).
/// - Linux: Secret Service through `secret-tool` (libsecret) when it is
///   available; otherwise a 0600 key file in the data directory. The
///   fallback is weaker (same folder as the ciphertext) and exists so a
///   headless/minimal desktop does not lose the license or fall back to
///   plaintext.
///
/// AES-GCM is implemented here in pure Dart because the app carries no
/// crypto dependency; it is covered by NIST test vectors in
/// test/secure_store_test.dart. Plaintext and keys are never logged.

/// Wraps/unwraps the random data key. [wrap] returns an opaque string
/// stored beside the ciphertext; [unwrap] reverses it.
abstract interface class LicenseKeyWrapper {
  Future<String> wrap(Uint8List key);
  Future<Uint8List> unwrap(String wrapped);
}

/// Restores Base64 padding dropped by older Windows builds.
///
/// Their native encoder removed the final character. When that
/// character was padding, the stored DPAPI blob (and the unwrapped
/// 32-byte key returned to Dart) is one character short and can be
/// recovered exactly by restoring the padding. A missing data
/// character cannot be invented; DPAPI still rejects that blob.
String repairLicenseBase64Padding(String value) {
  final trimmed = value.trim();
  // Opaque wrappers (Linux secret-service:<id>, file:v1) are not
  // Base64 blobs and must pass through untouched.
  if (!RegExp(r'^[A-Za-z0-9+/]+={0,2}$').hasMatch(trimmed)) return trimmed;
  return switch (trimmed.length % 4) {
    2 => '$trimmed==',
    3 => '$trimmed=',
    _ => trimmed,
  };
}

/// The platform wrapper for a store in [dataDir] (the directory only
/// matters for the Linux fallback key file).
LicenseKeyWrapper platformLicenseKeyWrapper(String dataDir) {
  if (Platform.isAndroid) return const _ChannelKeyWrapper('app/android');
  if (Platform.isWindows || Platform.isMacOS) {
    return const _ChannelKeyWrapper('app/desktop');
  }
  if (Platform.isLinux) return _LinuxKeyWrapper(dataDir);
  return _FileKeyWrapper(dataDir);
}

class _ChannelKeyWrapper implements LicenseKeyWrapper {
  const _ChannelKeyWrapper(this.channelName);
  final String channelName;

  @override
  Future<String> wrap(Uint8List key) async {
    final wrapped = await MethodChannel(channelName)
        .invokeMethod<String>('wrapLicenseKey', {'key': base64.encode(key)});
    if (wrapped == null || wrapped.isEmpty) {
      throw StateError('key wrapping unavailable');
    }
    return wrapped;
  }

  @override
  Future<Uint8List> unwrap(String wrapped) async {
    final key = await MethodChannel(channelName).invokeMethod<String>(
      'unwrapLicenseKey',
      {'wrapped': repairLicenseBase64Padding(wrapped)},
    );
    if (key == null) throw StateError('key unwrapping unavailable');
    final bytes = base64.decode(repairLicenseBase64Padding(key));
    if (bytes.length != 32) throw StateError('bad data key');
    return Uint8List.fromList(bytes);
  }
}

/// Linux: Secret Service via libsecret's `secret-tool`, with a 0600
/// key-file fallback when there is no secret service (headless, minimal
/// desktops). The key travels on stdin/stdout, never in argv.
class _LinuxKeyWrapper implements LicenseKeyWrapper {
  _LinuxKeyWrapper(this.dataDir);
  final String dataDir;

  static const _service = 'bluegate-vpn-license';

  Future<({int code, String out})> _secretTool(
    List<String> args, {
    String? stdinText,
  }) async {
    final process = await Process.start('secret-tool', args);
    if (stdinText != null) process.stdin.write(stdinText);
    await process.stdin.close();
    final out = await process.stdout.transform(utf8.decoder).join();
    // Drain stderr so the child cannot block on a full pipe; its text
    // is never logged (it could echo input on some builds).
    await process.stderr.drain<void>();
    return (code: await process.exitCode, out: out.trim());
  }

  @override
  Future<String> wrap(Uint8List key) async {
    final id = _randomId();
    try {
      final r = await _secretTool([
        'store',
        '--label=BlueGate VPN license key',
        'service',
        _service,
        'account',
        id,
      ], stdinText: base64.encode(key));
      if (r.code == 0) return 'secret-service:$id';
    } on ProcessException {
      // No secret-tool: fall through to the key file.
    }
    return _FileKeyWrapper(dataDir).wrap(key);
  }

  @override
  Future<Uint8List> unwrap(String wrapped) async {
    if (wrapped.startsWith('secret-service:')) {
      final id = wrapped.substring('secret-service:'.length);
      final r = await _secretTool([
        'lookup',
        'service',
        _service,
        'account',
        id,
      ]);
      if (r.code != 0 || r.out.isEmpty) {
        throw StateError('license key not in secret service');
      }
      final bytes = base64.decode(r.out);
      if (bytes.length != 32) throw StateError('bad data key');
      return Uint8List.fromList(bytes);
    }
    return _FileKeyWrapper(dataDir).unwrap(wrapped);
  }
}

/// Last-resort wrapper: the data key in a 0600 file beside the store.
/// Still keeps plaintext configs/token out of every file, but anyone who
/// can read the whole data folder can decrypt; documented as such.
class _FileKeyWrapper implements LicenseKeyWrapper {
  _FileKeyWrapper(this.dataDir);
  final String dataDir;

  File get _file => File('$dataDir${Platform.pathSeparator}xray-license.key');

  @override
  Future<String> wrap(Uint8List key) async {
    await _file.parent.create(recursive: true);
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(base64.encode(key), flush: true);
    if (!Platform.isWindows) {
      await Process.run('chmod', [
        '600',
        tmp.path,
      ]).catchError((_) => ProcessResult(0, 0, '', ''));
    }
    await tmp.rename(_file.path);
    return 'file:v1';
  }

  @override
  Future<Uint8List> unwrap(String wrapped) async {
    if (wrapped != 'file:v1') throw StateError('unknown key wrapping');
    final bytes = base64.decode((await _file.readAsString()).trim());
    if (bytes.length != 32) throw StateError('bad data key');
    return Uint8List.fromList(bytes);
  }
}

String _randomId() {
  final random = Random.secure();
  return base64Url
      .encode(List.generate(18, (_) => random.nextInt(256)))
      .replaceAll('=', '');
}

/// A sealed license section as stored in xray-profiles.json.
class SealedLicense {
  const SealedLicense({
    required this.wrappedKey,
    required this.nonce,
    required this.ciphertext,
  });

  final String wrappedKey;
  final Uint8List nonce;

  /// Ciphertext with the 16-byte GCM tag appended.
  final Uint8List ciphertext;

  Map<String, Object?> toJson() => {
    'alg': 'AES-256-GCM',
    'wrapped_key': wrappedKey,
    'nonce': base64.encode(nonce),
    'ciphertext': base64.encode(ciphertext),
  };

  static SealedLicense? fromJson(Object? j) {
    if (j is! Map<String, Object?> || j['alg'] != 'AES-256-GCM') return null;
    try {
      return SealedLicense(
        wrappedKey: j['wrapped_key'] as String,
        nonce: base64.decode(j['nonce'] as String),
        ciphertext: base64.decode(j['ciphertext'] as String),
      );
    } catch (_) {
      // Wrong-typed fields throw TypeError, not Exception.
      return null;
    }
  }
}

/// Seals/opens the license JSON with a data key held in memory after
/// first use. One instance per store.
class LicenseSealer {
  LicenseSealer(this._wrapper);

  final LicenseKeyWrapper _wrapper;
  Uint8List? _key;
  String? _wrappedKey;

  static final _aad = utf8.encode('bluegate-license-v1');

  Future<SealedLicense> seal(Map<String, Object?> plaintext) async {
    final key = await _dataKey();
    // Never write a wrapped key that has not just proved it can be
    // unwrapped back to this exact data key. This is the check
    // whose absence let Windows persist a truncated DPAPI blob and
    // report a successful login that vanished on restart.
    final verified = await _wrapper.unwrap(_wrappedKey!);
    if (!_sameBytes(verified, key)) {
      throw StateError('wrapped license key did not verify');
    }
    final random = Random.secure();
    final nonce = Uint8List.fromList(
      List.generate(12, (_) => random.nextInt(256)),
    );
    return SealedLicense(
      wrappedKey: _wrappedKey!,
      nonce: nonce,
      ciphertext: aesGcmEncrypt(
        key,
        nonce,
        utf8.encode(jsonEncode(plaintext)),
        _aad,
      ),
    );
  }

  /// Throws [FormatException] on tampering or a wrong/unavailable key.
  Future<Map<String, Object?>> open(SealedLicense sealed) async {
    final wrappedKey = repairLicenseBase64Padding(sealed.wrappedKey);
    final key = await _wrapper.unwrap(wrappedKey);
    _key = key;
    // Persist the repaired padding on the next save instead of
    // carrying the old truncated spelling forever.
    _wrappedKey = wrappedKey;
    final plain = aesGcmDecrypt(key, sealed.nonce, sealed.ciphertext, _aad);
    final decoded = jsonDecode(utf8.decode(plain));
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('sealed license is not an object');
    }
    return decoded;
  }

  Future<Uint8List> _dataKey() async {
    if (_key != null) return _key!;
    final random = Random.secure();
    final key = Uint8List.fromList(
      List.generate(32, (_) => random.nextInt(256)),
    );
    final wrappedKey = await _wrapper.wrap(key);
    final verified = await _wrapper.unwrap(wrappedKey);
    if (!_sameBytes(verified, key)) {
      throw StateError('wrapped license key did not verify');
    }
    _wrappedKey = wrappedKey;
    return _key = key;
  }

  static bool _sameBytes(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

// --- AES-256-GCM (encrypt-only AES core + GHASH), pure Dart. ---

final Uint8List _sbox = _buildSbox();

Uint8List _buildSbox() {
  int mul(int a, int b) {
    var r = 0;
    while (b != 0) {
      if (b & 1 != 0) r ^= a;
      a = ((a << 1) ^ (a & 0x80 != 0 ? 0x1b : 0)) & 0xff;
      b >>= 1;
    }
    return r;
  }

  int pow(int a, int e) {
    var r = 1;
    while (e != 0) {
      if (e & 1 != 0) r = mul(r, a);
      a = mul(a, a);
      e >>= 1;
    }
    return r;
  }

  final box = Uint8List(256);
  for (var i = 0; i < 256; i++) {
    final inv = i == 0 ? 0 : pow(i, 254);
    var s = inv;
    for (var k = 1; k <= 4; k++) {
      s ^= ((inv << k) | (inv >> (8 - k))) & 0xff;
    }
    box[i] = (s ^ 0x63) & 0xff;
  }
  return box;
}

int _xtime(int a) => ((a << 1) ^ (a & 0x80 != 0 ? 0x1b : 0)) & 0xff;

Uint8List _aes256EncryptBlock(Uint8List key, Uint8List block) {
  // Key expansion: 60 words for AES-256.
  final w = Uint8List(240);
  w.setRange(0, 32, key);
  var rcon = 1;
  for (var i = 8; i < 60; i++) {
    var t = [
      w[(i - 1) * 4],
      w[(i - 1) * 4 + 1],
      w[(i - 1) * 4 + 2],
      w[(i - 1) * 4 + 3],
    ];
    if (i % 8 == 0) {
      t = [_sbox[t[1]] ^ rcon, _sbox[t[2]], _sbox[t[3]], _sbox[t[0]]];
      rcon = _xtime(rcon);
    } else if (i % 8 == 4) {
      t = [_sbox[t[0]], _sbox[t[1]], _sbox[t[2]], _sbox[t[3]]];
    }
    for (var j = 0; j < 4; j++) {
      w[i * 4 + j] = w[(i - 8) * 4 + j] ^ t[j];
    }
  }
  final s = Uint8List.fromList(block);
  void addRoundKey(int round) {
    for (var i = 0; i < 16; i++) {
      s[i] ^= w[round * 16 + i];
    }
  }

  addRoundKey(0);
  for (var round = 1; round <= 14; round++) {
    for (var i = 0; i < 16; i++) {
      s[i] = _sbox[s[i]];
    }
    // ShiftRows (state is column-major: s[col*4+row]).
    final t = Uint8List.fromList(s);
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 4; col++) {
        s[col * 4 + row] = t[((col + row) % 4) * 4 + row];
      }
    }
    if (round < 14) {
      for (var col = 0; col < 4; col++) {
        final a = s.sublist(col * 4, col * 4 + 4);
        s[col * 4] = _xtime(a[0]) ^ (_xtime(a[1]) ^ a[1]) ^ a[2] ^ a[3];
        s[col * 4 + 1] = a[0] ^ _xtime(a[1]) ^ (_xtime(a[2]) ^ a[2]) ^ a[3];
        s[col * 4 + 2] = a[0] ^ a[1] ^ _xtime(a[2]) ^ (_xtime(a[3]) ^ a[3]);
        s[col * 4 + 3] = (_xtime(a[0]) ^ a[0]) ^ a[1] ^ a[2] ^ _xtime(a[3]);
      }
    }
    addRoundKey(round);
  }
  return s;
}

Uint8List _ghash(Uint8List h, List<int> data) {
  // Multiply in GF(2^128) with the GCM polynomial, bit by bit. Data is
  // small (a license section), so clarity beats speed here.
  Uint8List mul(Uint8List x, Uint8List y) {
    final z = Uint8List(16);
    final v = Uint8List.fromList(y);
    for (var i = 0; i < 128; i++) {
      if (x[i >> 3] & (0x80 >> (i & 7)) != 0) {
        for (var j = 0; j < 16; j++) {
          z[j] ^= v[j];
        }
      }
      final lsb = v[15] & 1;
      for (var j = 15; j > 0; j--) {
        v[j] = (v[j] >> 1) | ((v[j - 1] & 1) << 7);
      }
      v[0] >>= 1;
      if (lsb != 0) v[0] ^= 0xe1;
    }
    return z;
  }

  var y = Uint8List(16);
  for (var off = 0; off < data.length; off += 16) {
    final block = Uint8List(16);
    final end = min(off + 16, data.length);
    block.setRange(0, end - off, data.sublist(off, end));
    for (var j = 0; j < 16; j++) {
      block[j] ^= y[j];
    }
    y = mul(block, h);
  }
  return y;
}

Uint8List _gcmTag(
  Uint8List key,
  Uint8List nonce,
  List<int> aad,
  List<int> ciphertext,
) {
  final h = _aes256EncryptBlock(key, Uint8List(16));
  final lengths = Uint8List(16);
  void putBits(int offset, int bytes) {
    var bits = bytes * 8;
    for (var i = 7; i >= 0; i--) {
      lengths[offset + i] = bits & 0xff;
      bits >>= 8;
    }
  }

  putBits(0, aad.length);
  putBits(8, ciphertext.length);
  final paddedAad = [...aad];
  while (paddedAad.length % 16 != 0) {
    paddedAad.add(0);
  }
  final paddedCipher = [...ciphertext];
  while (paddedCipher.length % 16 != 0) {
    paddedCipher.add(0);
  }
  final s = _ghash(h, [...paddedAad, ...paddedCipher, ...lengths]);
  final j0 = Uint8List(16)..setRange(0, 12, nonce);
  j0[15] = 1;
  final mask = _aes256EncryptBlock(key, j0);
  return Uint8List.fromList([for (var i = 0; i < 16; i++) s[i] ^ mask[i]]);
}

Uint8List _gcmCrypt(Uint8List key, Uint8List nonce, List<int> input) {
  final out = Uint8List(input.length);
  final counter = Uint8List(16)..setRange(0, 12, nonce);
  for (var off = 0; off < input.length; off += 16) {
    var n = 2 + off ~/ 16;
    for (var i = 15; i >= 12; i--) {
      counter[i] = n & 0xff;
      n >>= 8;
    }
    final stream = _aes256EncryptBlock(key, counter);
    final end = min(off + 16, input.length);
    for (var i = off; i < end; i++) {
      out[i] = input[i] ^ stream[i - off];
    }
  }
  return out;
}

/// AES-256-GCM encrypt; returns ciphertext with the tag appended.
/// [nonce] must be 12 bytes and unique per key.
Uint8List aesGcmEncrypt(
  Uint8List key,
  Uint8List nonce,
  List<int> plaintext,
  List<int> aad,
) {
  final ciphertext = _gcmCrypt(key, nonce, plaintext);
  return Uint8List.fromList([
    ...ciphertext,
    ..._gcmTag(key, nonce, aad, ciphertext),
  ]);
}

/// AES-256-GCM decrypt of ciphertext+tag. Throws [FormatException]
/// when the tag does not verify (tampering or wrong key).
Uint8List aesGcmDecrypt(
  Uint8List key,
  Uint8List nonce,
  List<int> sealed,
  List<int> aad,
) {
  if (sealed.length < 16) {
    throw const FormatException('sealed data too short');
  }
  final ciphertext = sealed.sublist(0, sealed.length - 16);
  final tag = sealed.sublist(sealed.length - 16);
  final expected = _gcmTag(key, nonce, aad, ciphertext);
  var diff = 0;
  for (var i = 0; i < 16; i++) {
    diff |= tag[i] ^ expected[i];
  }
  if (diff != 0) {
    throw const FormatException('sealed data failed authentication');
  }
  return _gcmCrypt(key, nonce, ciphertext);
}
