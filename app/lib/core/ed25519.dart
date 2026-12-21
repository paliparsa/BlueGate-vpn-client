/// Pure-Dart Ed25519 signature verification (RFC 8032), verify-only.
///
/// Security package 2: the shop signs entitlement/catalog tokens
/// with a private key that never leaves the shop; the app verifies
/// offline against the shop public key it pinned on an authenticated
/// refresh. No signing key exists in the app, so an extracted device
/// token can no longer mint entitlement/catalog tokens (the legacy
/// HMAC key was derived from that token).
///
/// Verification is strict: canonical point decoding (y < p), the
/// cofactorless equation [S]B = R + [k]A with k = SHA-512(R||A||M)
/// mod L, S < L, and small-order public keys / R points rejected.
/// Implemented with BigInt extended twisted-Edwards coordinates;
/// messages here are small signed tokens, so this is plenty fast.
library;

final _p = (BigInt.one << 255) - BigInt.from(19);
final _l = BigInt.parse(
  '7237005577332262213973186563042994240857116359379907606001950938285454250989',
);
final _d = (BigInt.from(-121665) * BigInt.from(121666).modInverse(_p)) % _p;
final _i = BigInt.two.modPow((_p - BigInt.one) ~/ BigInt.from(4), _p);

BigInt _mod(BigInt x) => x % _p;

/// Extended coordinates (X, Y, Z, T) with x = X/Z, y = Y/Z, T = XY/Z.
class _Point {
  const _Point(this.x, this.y, this.z, this.t);
  final BigInt x, y, z, t;
}

final _identity = _Point(BigInt.zero, BigInt.one, BigInt.one, BigInt.zero);

_Point _add(_Point p1, _Point p2) {
  final a = _mod((p1.y - p1.x) * (p2.y - p2.x));
  final b = _mod((p1.y + p1.x) * (p2.y + p2.x));
  final c = _mod(BigInt.two * _d * p1.t * p2.t);
  final dd = _mod(BigInt.two * p1.z * p2.z);
  final e = _mod(b - a);
  final f = _mod(dd - c);
  final g = _mod(dd + c);
  final h = _mod(b + a);
  return _Point(_mod(e * f), _mod(g * h), _mod(f * g), _mod(e * h));
}

_Point _double(_Point p1) {
  final a = _mod(p1.x * p1.x);
  final b = _mod(p1.y * p1.y);
  final c = _mod(BigInt.two * p1.z * p1.z);
  final dd = _mod(-a);
  final e = _mod((p1.x + p1.y) * (p1.x + p1.y) - a - b);
  final g = _mod(dd + b);
  final f = _mod(g - c);
  final h = _mod(dd - b);
  return _Point(_mod(e * f), _mod(g * h), _mod(f * g), _mod(e * h));
}

_Point _scalarMult(_Point point, BigInt scalar) {
  var result = _identity;
  var addend = point;
  var s = scalar;
  while (s > BigInt.zero) {
    if (s.isOdd) result = _add(result, addend);
    addend = _double(addend);
    s >>= 1;
  }
  return result;
}

bool _isIdentity(_Point p) =>
    _mod(p.x) == BigInt.zero && _mod(p.y - p.z) == BigInt.zero;

bool _equal(_Point a, _Point b) =>
    _mod(a.x * b.z - b.x * a.z) == BigInt.zero &&
    _mod(a.y * b.z - b.y * a.z) == BigInt.zero;

/// Decodes a compressed point; null on any non-canonical/invalid
/// encoding or a small-order point.
_Point? _decode(List<int> bytes) {
  if (bytes.length != 32) return null;
  final sign = (bytes[31] & 0x80) != 0;
  var y = BigInt.zero;
  for (var i = 31; i >= 0; i--) {
    y = (y << 8) | BigInt.from(i == 31 ? bytes[i] & 0x7f : bytes[i]);
  }
  if (y >= _p) return null; // non-canonical
  final yy = _mod(y * y);
  final u = _mod(yy - BigInt.one);
  final v = _mod(_d * yy + BigInt.one);
  // p = 5 (mod 8): x = u v^3 (u v^7)^((p-5)/8)
  final v3 = _mod(v * v * v);
  final v7 = _mod(v3 * v3 * v);
  var x = _mod(
    u * v3 * _mod(u * v7).modPow((_p - BigInt.from(5)) ~/ BigInt.from(8), _p),
  );
  final vx2 = _mod(v * x * x);
  if (vx2 == _mod(-u)) {
    x = _mod(x * _i);
  } else if (vx2 != u) {
    return null; // not on the curve
  }
  if (x == BigInt.zero && sign) return null;
  if (x.isOdd != sign) x = _p - x;
  final point = _Point(x, y, BigInt.one, _mod(x * y));
  // Reject small-order points (identity included): [8]P == identity.
  if (_isIdentity(_scalarMult(point, BigInt.from(8)))) return null;
  return point;
}

_Point get _base {
  final by = _mod(BigInt.from(4) * BigInt.from(5).modInverse(_p));
  // Bx is the even root for By = 4/5; decode the canonical encoding.
  final encoded = List<int>.filled(32, 0);
  var y = by;
  for (var i = 0; i < 32; i++) {
    encoded[i] = (y & BigInt.from(0xff)).toInt();
    y >>= 8;
  }
  // Sign bit 0 = even x, which is the base point.
  return _decode(encoded)!;
}

BigInt _leInt(List<int> bytes) {
  var v = BigInt.zero;
  for (var i = bytes.length - 1; i >= 0; i--) {
    v = (v << 8) | BigInt.from(bytes[i] & 0xff);
  }
  return v;
}

/// True iff [signature] (64 bytes) is a valid Ed25519 signature of
/// [message] under [publicKey] (32 raw bytes).
bool ed25519Verify({
  required List<int> publicKey,
  required List<int> message,
  required List<int> signature,
}) {
  try {
    if (publicKey.length != 32 || signature.length != 64) return false;
    final a = _decode(publicKey);
    if (a == null) return false;
    final rBytes = signature.sublist(0, 32);
    final r = _decode(rBytes);
    if (r == null) return false;
    final s = _leInt(signature.sublist(32));
    if (s >= _l) return false;
    final k = _leInt(sha512([...rBytes, ...publicKey, ...message])) % _l;
    final left = _scalarMult(_base, s);
    final right = _add(r, _scalarMult(a, k));
    return _equal(left, right);
  } on Exception {
    return false;
  }
}

// ---------- SHA-512 (FIPS 180-4), BigInt words ----------

final _mask64 = (BigInt.one << 64) - BigInt.one;

const _k512 = <String>[
  '428a2f98d728ae22',
  '7137449123ef65cd',
  'b5c0fbcfec4d3b2f',
  'e9b5dba58189dbbc',
  '3956c25bf348b538',
  '59f111f1b605d019',
  '923f82a4af194f9b',
  'ab1c5ed5da6d8118',
  'd807aa98a3030242',
  '12835b0145706fbe',
  '243185be4ee4b28c',
  '550c7dc3d5ffb4e2',
  '72be5d74f27b896f',
  '80deb1fe3b1696b1',
  '9bdc06a725c71235',
  'c19bf174cf692694',
  'e49b69c19ef14ad2',
  'efbe4786384f25e3',
  '0fc19dc68b8cd5b5',
  '240ca1cc77ac9c65',
  '2de92c6f592b0275',
  '4a7484aa6ea6e483',
  '5cb0a9dcbd41fbd4',
  '76f988da831153b5',
  '983e5152ee66dfab',
  'a831c66d2db43210',
  'b00327c898fb213f',
  'bf597fc7beef0ee4',
  'c6e00bf33da88fc2',
  'd5a79147930aa725',
  '06ca6351e003826f',
  '142929670a0e6e70',
  '27b70a8546d22ffc',
  '2e1b21385c26c926',
  '4d2c6dfc5ac42aed',
  '53380d139d95b3df',
  '650a73548baf63de',
  '766a0abb3c77b2a8',
  '81c2c92e47edaee6',
  '92722c851482353b',
  'a2bfe8a14cf10364',
  'a81a664bbc423001',
  'c24b8b70d0f89791',
  'c76c51a30654be30',
  'd192e819d6ef5218',
  'd69906245565a910',
  'f40e35855771202a',
  '106aa07032bbd1b8',
  '19a4c116b8d2d0c8',
  '1e376c085141ab53',
  '2748774cdf8eeb99',
  '34b0bcb5e19b48a8',
  '391c0cb3c5c95a63',
  '4ed8aa4ae3418acb',
  '5b9cca4f7763e373',
  '682e6ff3d6b2b8a3',
  '748f82ee5defb2fc',
  '78a5636f43172f60',
  '84c87814a1f0ab72',
  '8cc702081a6439ec',
  '90befffa23631e28',
  'a4506cebde82bde9',
  'bef9a3f7b2c67915',
  'c67178f2e372532b',
  'ca273eceea26619c',
  'd186b8c721c0c207',
  'eada7dd6cde0eb1e',
  'f57d4f7fee6ed178',
  '06f067aa72176fba',
  '0a637dc5a2c898a6',
  '113f9804bef90dae',
  '1b710b35131c471b',
  '28db77f523047d84',
  '32caab7b40c72493',
  '3c9ebe0a15c9bebc',
  '431d67c49c100d4c',
  '4cc5d4becb3e42b6',
  '597f299cfc657e2a',
  '5fcb6fab3ad6faec',
  '6c44198c4a475817',
];

List<int> sha512(List<int> input) {
  BigInt w(String hex) => BigInt.parse(hex, radix: 16);
  var h = [
    w('6a09e667f3bcc908'),
    w('bb67ae8584caa73b'),
    w('3c6ef372fe94f82b'),
    w('a54ff53a5f1d36f1'),
    w('510e527fade682d1'),
    w('9b05688c2b3e6c1f'),
    w('1f83d9abfb41bd6b'),
    w('5be0cd19137e2179'),
  ];
  final k = [for (final s in _k512) w(s)];
  BigInt rotr(BigInt x, int n) => ((x >> n) | (x << (64 - n))) & _mask64;

  final bitLen = input.length * 8;
  final padded = [...input, 0x80];
  while (padded.length % 128 != 112) {
    padded.add(0);
  }
  // 128-bit length; messages here are far below 2^64 bits.
  for (var i = 0; i < 8; i++) {
    padded.add(0);
  }
  for (var i = 7; i >= 0; i--) {
    padded.add((bitLen >> (8 * i)) & 0xff);
  }

  for (var block = 0; block < padded.length; block += 128) {
    final words = List<BigInt>.filled(80, BigInt.zero);
    for (var t = 0; t < 16; t++) {
      var v = BigInt.zero;
      for (var i = 0; i < 8; i++) {
        v = (v << 8) | BigInt.from(padded[block + t * 8 + i] & 0xff);
      }
      words[t] = v;
    }
    for (var t = 16; t < 80; t++) {
      final x = words[t - 15], y = words[t - 2];
      final s0 = rotr(x, 1) ^ rotr(x, 8) ^ (x >> 7);
      final s1 = rotr(y, 19) ^ rotr(y, 61) ^ (y >> 6);
      words[t] = (words[t - 16] + s0 + words[t - 7] + s1) & _mask64;
    }
    var [a, b, c, d, e, f, g, hh] = h;
    for (var t = 0; t < 80; t++) {
      final s1 = rotr(e, 14) ^ rotr(e, 18) ^ rotr(e, 41);
      final ch = (e & f) ^ ((~e & _mask64) & g);
      final temp1 = (hh + s1 + ch + k[t] + words[t]) & _mask64;
      final s0 = rotr(a, 28) ^ rotr(a, 34) ^ rotr(a, 39);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & _mask64;
      hh = g;
      g = f;
      f = e;
      e = (d + temp1) & _mask64;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & _mask64;
    }
    h = [
      (h[0] + a) & _mask64,
      (h[1] + b) & _mask64,
      (h[2] + c) & _mask64,
      (h[3] + d) & _mask64,
      (h[4] + e) & _mask64,
      (h[5] + f) & _mask64,
      (h[6] + g) & _mask64,
      (h[7] + hh) & _mask64,
    ];
  }
  return [
    for (final word in h)
      for (var i = 7; i >= 0; i--)
        ((word >> (8 * i)) & BigInt.from(0xff)).toInt(),
  ];
}
