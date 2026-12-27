// Synthetic test crops. These shapes and their names are never passed to the
// trainer. Only the app's normal segment -> observe -> illustrate path runs.
import 'dart:io';
import 'dart:math';

import 'package:image/image.dart' as im;
import 'package:nemu/features/scan/drawing_model.dart';
import 'package:nemu/features/scan/sprite.dart';
import 'package:nemu/features/scan/splash.dart';

const subjects = [
  'Gunting',
  'Pengering rambut',
  'Gembok',
  'Wajan',
  'Dumbel',
  'Sekop',
];
im.Image sampleCrop(String name) {
  final crop = im.Image(width: side, height: side);
  const bg = 0xdbd3c0, steel = 0x708593, black = 0x232842;
  for (final p in crop) {
    final x = p.x - 112, y = p.y - 112;
    bool oval(int cx, int cy, int w, int h) =>
        pow((x - cx) / w, 2) + pow((y - cy) / h, 2) < 1;
    bool rect(int cx, int cy, int w, int h) =>
        (x - cx).abs() <= w && (y - cy).abs() <= h;
    var color = bg;
    switch (name) {
      case 'Gunting':
        if (y >= -85 &&
            y < 49 &&
            (x.abs() - (y - 2).abs() * .56).abs() <
                11 + min(0, (y + 55) * .27)) {
          color = steel;
        }
        for (final cx in [-32, 32]) {
          if (oval(cx, 55, 30, 34)) color = 0xe23552;
          if (oval(cx, 55, 16, 20)) color = bg;
        }
        if (oval(0, 2, 8, 8)) color = black;
      case 'Pengering rambut':
        if (y > -15 && y < 83 && (x - 40 + y * .26).abs() < 20) {
          color = 0x854cbd;
        }
        if (rect(10, 25, 9, 14)) color = black;
        if (rect(-65, -33, 24, 21)) color = black;
        if (oval(41, -33, 51, 46) ||
            (x >= -53 && x < 42 && (y + 33).abs() < 27 + (x + 53) * .195)) {
          color = 0x854cbd;
        }
        if (oval(65, -33, 13, 31)) color = black;
      case 'Gembok':
        if (oval(0, -40, 52, 52) || rect(0, -19, 51, 21)) color = steel;
        if (oval(0, -40, 31, 31) || rect(0, -19, 31, 21)) color = bg;
        if (rect(0, 35, 72, 49)) color = 0xf9ac24;
        if (oval(0, 23, 16, 16) || rect(0, 40, 9, 19)) color = black;
      case 'Wajan':
        if (rect(47, -14, 52, 10)) color = 0xec6038;
        if (oval(-37, 0, 60, 60)) color = 0xec6038;
        if (oval(-37, 0, 48, 48)) color = 0x363f59;
      case 'Dumbel':
        if (rect(0, 0, 97, 14)) color = steel;
        if (rect(-54, 0, 14, 56) ||
            rect(54, 0, 14, 56) ||
            rect(-79, 0, 10, 41) ||
            rect(79, 0, 10, 41)) {
          color = 0x167b9a;
        }
      case 'Sekop':
        if (rect(0, -69, 37, 22)) color = 0x32a68c;
        if (rect(0, -69, 24, 10)) color = bg;
        if (rect(0, -8, 10, 55)) color = 0x974c24;
        if (rect(0, 44, 46, 22) || y > 56 && oval(0, 56, 46, 39)) {
          color = 0x32a68c;
        }
    }
    final shade = (x * .08 + y * .06).round();
    p.setRgb(
      (color >> 16) - shade,
      (color >> 8 & 255) - shade,
      (color & 255) - shade,
    );
  }
  return crop;
}

void main() {
  final model = DrawingModel(
    File('assets/models/nemu-sprites.bin').readAsBytesSync(),
  );
  final sheet = im.Image(width: 264 * 5, height: 156 * 5);
  im.fill(sheet, color: im.ColorRgb8(33, 44, 60));
  for (final (i, name) in subjects.indexed) {
    final crop = sampleCrop(name);
    final sprite = illustrate(model, observe(segment(crop))!, name);
    if (sprite.motif != null) throw StateError('Named motif in validation');
    final x = (2 + (i % 2) * 132) * 5, y = (2 + (i ~/ 2) * 52) * 5;
    im.compositeImage(sheet, crop, dstX: x, dstY: y, dstW: 240, dstH: 240);
    im.compositeImage(
      sheet,
      im.decodePng(splashArt(sprite.png))!,
      dstX: x + 240,
      dstY: y,
      dstW: 400,
      dstH: 240,
    );
  }
  File('build/unseen.png').writeAsBytesSync(im.encodePng(sheet));
}
