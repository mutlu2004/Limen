/// Zaman sıralı UUIDv7 üretimi (RFC 9562).
library;

import 'dart:math';
import 'dart:typed_data';

/// Kimlik üretici soyutlaması; testlerde tohumlanabilir bir uygulama verilebilir.
abstract interface class IdGenerator {
  String next();
}

/// 48 bit zaman + rastgelelik taşıyan UUIDv7 üretir.
class UuidV7Generator implements IdGenerator {
  UuidV7Generator({Random? random, DateTime Function()? clock})
    : _random = random ?? Random.secure(),
      _clock = clock ?? DateTime.now;

  final Random _random;
  final DateTime Function() _clock;

  @override
  String next() => uuidV7(now: _clock(), random: _random);
}

String uuidV7({DateTime? now, Random? random}) {
  final Random rng = random ?? Random.secure();
  final int ms = (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch;
  final Uint8List bytes = Uint8List(16);

  // 48 bit big-endian Unix epoch ms.
  bytes[0] = (ms >> 40) & 0xFF;
  bytes[1] = (ms >> 32) & 0xFF;
  bytes[2] = (ms >> 24) & 0xFF;
  bytes[3] = (ms >> 16) & 0xFF;
  bytes[4] = (ms >> 8) & 0xFF;
  bytes[5] = ms & 0xFF;

  for (int i = 6; i < 16; i++) {
    bytes[i] = rng.nextInt(256);
  }
  // Sürüm 7.
  bytes[6] = (bytes[6] & 0x0F) | 0x70;
  // RFC 9562 varyantı (10xx).
  bytes[8] = (bytes[8] & 0x3F) | 0x80;

  final StringBuffer out = StringBuffer();
  for (int i = 0; i < 16; i++) {
    if (i == 4 || i == 6 || i == 8 || i == 10) out.write('-');
    out.write(bytes[i].toRadixString(16).padLeft(2, '0'));
  }
  return out.toString();
}
