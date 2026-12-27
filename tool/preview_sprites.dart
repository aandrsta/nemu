// Render deterministic samples of the shipped model without camera access.
import 'dart:io';

import 'package:image/image.dart' as im;

import 'package:nemu/features/scan/drawing_model.dart';
import 'package:nemu/features/scan/sprite.dart';

void main() {
  final model = DrawingModel(
    File('assets/models/nemu-sprites.bin').readAsBytesSync(),
  );
  final names = [
    'Kacamata',
    'Kacamata hitam',
    'Kacamata',
    'Cangkir',
    'Cangkir',
    'Botol',
    'Kamera',
    'Buku',
    'Jam',
    'Tas',
    'Bunga',
    'Jamur',
    'Kerang',
    'Lampu',
    'Kucing',
    'Perahu',
    'Radio',
    'Payung',
    'Kunci',
    'Kupu-kupu',
  ];
  final sheet = im.Image(width: 40 * 5, height: 40 * 4);
  im.fill(sheet, color: im.ColorRgb8(220, 244, 241));
  for (final (i, name) in names.indexed) {
    final ref = Appearance(
      [0xa45132, 0x30344a, 0x008d91, 0x2876ce, 0xd23845][i % 5],
      0xffedc9,
      [1.8, 3.6, 2.5, 1.28, 1.52][i % 5],
      .5,
      i == 0 ? 1 : 0,
      false,
    );
    final art = illustrate(model, ref, name);
    im.compositeImage(
      sheet,
      im.decodePng(art.png)!,
      dstX: 4 + 40 * (i % 5),
      dstY: 4 + 40 * (i ~/ 5),
    );
  }
  final large = im.copyResize(
    sheet,
    width: 1000,
    interpolation: im.Interpolation.nearest,
  );
  File('build/nemu-illustrations.png').writeAsBytesSync(im.encodePng(large));
}
