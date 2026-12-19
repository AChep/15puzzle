import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/api.dart';
import 'package:pointycastle/stream/salsa20.dart';

// Interoperability with v2 saves only. Never use these constants for new data.
Salsa20Engine _legacyCipher(bool writing) => Salsa20Engine()
  ..init(
    writing,
    ParametersWithIV<KeyParameter>(
      KeyParameter(utf8.encode('Ro9ndPUceXQQL8GS')),
      utf8.encode('84bgee3v'),
    ),
  );

String decodeLegacyState(String value) =>
    utf8.decode(_legacyCipher(false).process(base64Decode(value)));

String encodeLegacyState(String value) => base64Encode(
  _legacyCipher(true).process(Uint8List.fromList(utf8.encode(value))),
);
