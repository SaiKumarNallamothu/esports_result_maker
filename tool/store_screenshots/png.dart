import 'dart:io';
import 'dart:typed_data';

/// Encodes opaque RGBA pixels as a 24-bit PNG. Play Console wants store
/// graphics without an alpha channel, which Flutter's own encoder always adds.
Uint8List encodeRgbPng(Uint8List rgba, int width, int height) {
  final stride = width * 3 + 1;
  final rows = Uint8List(stride * height);
  var from = 0;
  for (var y = 0; y < height; y++) {
    final start = y * stride;
    rows[start] = 1; // "Sub" filter: each byte minus the pixel to its left.
    for (var x = 0; x < width; x++) {
      for (var c = 0; c < 3; c++) {
        final left = x == 0 ? 0 : rgba[from + c - 4];
        rows[start + 1 + x * 3 + c] = (rgba[from + c] - left) & 0xFF;
      }
      from += 4;
    }
  }

  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // bits per channel
    ..setUint8(9, 2); // RGB
  final png = BytesBuilder()..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final body = [...type.codeUnits, ...data];
    png
      ..add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List())
      ..add(body)
      ..add((ByteData(4)..setUint32(0, _crc(body))).buffer.asUint8List());
  }

  chunk('IHDR', header.buffer.asUint8List());
  chunk('IDAT', ZLibCodec(level: 9).encode(rows));
  chunk('IEND', const []);
  return png.toBytes();
}

final _table = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = c.isOdd ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _table[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}
