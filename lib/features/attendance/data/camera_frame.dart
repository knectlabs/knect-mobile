import 'dart:typed_data';

/// Packs Android YUV420 planes, including row padding and interleaved chroma,
/// into the NV21 layout accepted by ML Kit's byte input.
Uint8List yuv420ToNv21({
  required int width,
  required int height,
  required Uint8List y,
  required Uint8List u,
  required Uint8List v,
  required int yRowStride,
  required int uRowStride,
  required int vRowStride,
  required int uPixelStride,
  required int vPixelStride,
}) {
  if (width <= 0 || height <= 0 || width.isOdd || height.isOdd) {
    throw const FormatException(
        'Camera frame dimensions must be positive and even.');
  }
  final result = Uint8List(width * height * 3 ~/ 2);
  var offset = 0;
  for (var row = 0; row < height; row++) {
    final start = row * yRowStride;
    result.setRange(offset, offset + width, y, start);
    offset += width;
  }
  for (var row = 0; row < height ~/ 2; row++) {
    for (var column = 0; column < width ~/ 2; column++) {
      result[offset++] = v[row * vRowStride + column * vPixelStride];
      result[offset++] = u[row * uRowStride + column * uPixelStride];
    }
  }
  return result;
}
