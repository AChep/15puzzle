import 'dart:convert';

import 'package:pointycastle/api.dart';
import 'package:pointycastle/stream/salsa20.dart';

import 'board.dart';
import 'snapshot.dart';

// Interoperability with v2 saves only. Never use these constants for new data.
Salsa20Engine _legacyCipher() => Salsa20Engine()
  ..init(
    false,
    ParametersWithIV<KeyParameter>(
      KeyParameter(utf8.encode('Ro9ndPUceXQQL8GS')),
      utf8.encode('84bgee3v'),
    ),
  );

String decodeLegacyState(String value) =>
    utf8.decode(_legacyCipher().process(base64Decode(value)));

Snapshot readLegacy(String value, int now) {
  if (value.length > 16384) throw const FormatException('Oversize save');
  final fields = jsonDecode(decodeLegacyState(value));
  if (fields is! Map<String, dynamic>) {
    throw const FormatException('Invalid save');
  }
  int field(String key) => switch (fields[key]) {
    final int value => value,
    _ => throw FormatException('Expected integer at $key'),
  };

  final size = field('3_0');
  if (!Board.sizes.contains(size)) throw const FormatException('Invalid size');
  final tiles = List.filled(size * size, -1);
  int position(String prefix) {
    final x = field('${prefix}_0');
    final y = field('${prefix}_1');
    if (x < 0 || x >= size || y < 0 || y >= size) {
      throw const FormatException('Invalid position');
    }
    return y * size + x;
  }

  tiles[position('3_1')] = 0;
  for (var i = 0; i < tiles.length - 1; i++) {
    final key = '3_${i + 2}';
    if (field('${key}_0') != i || position('${key}_1') != i) {
      throw const FormatException('Unexpected tile');
    }
    tiles[position('${key}_2')] = i + 1;
  }
  final snapshot = Snapshot(
    Board.fromTiles(size, tiles),
    startedAt: field('1'),
    steps: field('2'),
  );
  snapshot.validate(elapsed: field('0'), now: now);
  return snapshot;
}
