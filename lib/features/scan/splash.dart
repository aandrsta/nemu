import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as im;

// Presentation only. The stored PNG remains transparent for the room and map.
final _stage = _paintStage();
im.Image _paintStage() {
  final stage = im.Image(width: 80, height: 48);
  void put(int x, int y, int rgb) =>
      stage.setPixelRgb(x, y, rgb >> 16, rgb >> 8 & 255, rgb & 255);
  void span(int x, int y, int length, int rgb) {
    for (int i = 0; i < length; i++) {
      put(x + i, y, rgb);
    }
  }

  const sky = [
    0x293650,
    0x384c68,
    0x476783,
    0x58889a,
    0x78b3b5,
    0x9cd5cc,
    0xbcebd7,
    0xe3fada,
    0xffefbf,
  ];
  for (int y = 0; y < 48; y++) {
    for (int x = 0; x < 80; x++) {
      final dx = x - 39.5, dy = y - 24;
      final distance = sqrt(dx * dx + dy * dy);
      final beam = sin(atan2(dy, dx) * 18 + .4) > .38 && distance < 34;
      final level =
          10 -
          distance / 4.45 +
          (beam ? .85 : 0) +
          ((x + y).isOdd ? -.16 : .16);
      put(x, y, sky[level.floor().clamp(0, 8)]);
    }
  }
  // Two layers of clouds frame the low skyline.
  for (final mirror in [false, true]) {
    for (int layer = 0; layer < 2; layer++) {
      for (int x = 0; x < 40; x++) {
        final top =
            (27 +
                    x * .37 +
                    layer * 6 -
                    2.1 * sin(x * .43 + layer * 3 + (mirror ? 1.2 : 0)))
                .round();
        for (int y = top; y < 48; y++) {
          final highlight = y == top;
          put(
            mirror ? 79 - x : x,
            y,
            layer == 0
                ? (highlight ? 0xcef9dd : 0x79b9b9)
                : (highlight ? 0x8ddace : 0x486d87),
          );
        }
      }
    }
  }
  void ellipse(int y, int width, int depth, int color) {
    for (int j = -depth; j <= depth; j++) {
      final dx = (width * sqrt(1 - pow(j / (depth + .3), 2))).round();
      span(40 - dx, y + j, dx * 2, color);
    }
  }

  ellipse(42, 28, 4, 0x293650);
  ellipse(41, 27, 4, 0x53929b);
  ellipse(40, 27, 4, 0x86ffde);
  ellipse(39, 27, 4, 0x334966);
  ellipse(38, 27, 4, 0xfff4d5);
  ellipse(38, 25, 3, 0x98e8d2);
  ellipse(38, 20, 2, 0x65b3b5);
  ellipse(38, 14, 1, 0x477489);
  for (final (x, y, r) in [
    (15, 13, 3),
    (21, 26, 2),
    (6, 21, 1),
    (25, 6, 1),
    (58, 9, 2),
    (66, 21, 3),
    (74, 8, 1),
    (59, 30, 1),
    (8, 40, 1),
    (70, 38, 1),
  ]) {
    for (int j = -r; j <= r; j++) {
      final w = (r * pow(1 - j.abs() / r, 3)).round();
      span(x - w, y + j, 1 + w * 2, 0xffd472);
      if (j.abs() < r) put(x, y + j, 0xffffe2);
    }
  }
  for (final (x, y) in [
    (4, 6),
    (9, 10),
    (19, 4),
    (27, 16),
    (12, 24),
    (53, 4),
    (68, 12),
    (76, 24),
    (57, 20),
    (62, 16),
    (12, 35),
    (72, 30),
  ]) {
    put(x, y, 0xffffe2);
  }
  return stage;
}

Uint8List splashArt(Uint8List png) {
  final sprite = im.decodePng(png)!;
  final frame = _stage.clone();
  im.compositeImage(frame, sprite, dstX: 24, dstY: 8, dstW: 32, dstH: 32);
  return im.encodePng(frame, level: 1);
}
