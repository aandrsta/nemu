import 'dart:io';

import 'package:image/image.dart' as im;
import 'package:nemu/features/scan/drawing_model.dart';
import 'package:nemu/features/scan/splash.dart';
import 'package:nemu/features/scan/sprite.dart';

void main() {
  final model = DrawingModel(
    File('assets/models/nemu-sprites.bin').readAsBytesSync(),
  );
  final sheet = im.Image(width: 162, height: 98);
  for (final (i, (base, trim, aspect, cable)) in [
    (0x191a20, 0x39dccc, .55, true),
    (0xf1ece4, 0x7183a5, .75, false),
    (0xd9404a, 0xffcd60, .88, true),
    (0x3871c5, 0x83fcf6, .57, false),
  ].indexed) {
    final ref = Appearance(base, trim, aspect, .75, .5, false, cable: cable);
    final art = illustrate(model, ref, 'Tetikus');
    im.compositeImage(
      sheet,
      im.decodePng(splashArt(art.png))!,
      dstX: i % 2 * 82,
      dstY: i ~/ 2 * 50,
    );
  }
  final large = im.copyResize(
    sheet,
    width: 1134,
    interpolation: im.Interpolation.nearest,
  );
  File('build/tetikus.png').writeAsBytesSync(im.encodePng(large));
}
