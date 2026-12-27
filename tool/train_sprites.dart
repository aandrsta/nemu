// Regenerate with dart tool/train_sprites.dart. Training data consists entirely
// of Nemu illustrations constructed here. No photos or external datasets.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:nemu/features/scan/drawing_model.dart';

const air = PaintId.air,
    body = PaintId.body,
    accent = PaintId.accent,
    glass = PaintId.glass,
    shine = PaintId.glint,
    ink = PaintId.ink,
    light = PaintId.light,
    shade = PaintId.shade,
    cream = PaintId.cream,
    green = PaintId.stem,
    gold = PaintId.gold;

// Original training illustrations in material space. Continuous dimensions
// allow training on in-between designs, including narrow and wide frames.
Uint8List example(Motif kind, double u, double v) {
  final buffer = Uint8List(cells);
  void dot(num x, num y, PaintId p) {
    final i = x.round(), j = y.round();
    if (i >= 2 && i < 30 && j >= 2 && j < 30) buffer[j * grid + i] = p.index;
  }

  void rect(num x, num y, num w, num h, PaintId p) {
    for (var j = 0; j < h.round(); j++) {
      for (var i = 0; i < w.round(); i++) {
        dot(x + i, y + j, p);
      }
    }
  }

  void line(num x, num y, num x2, num y2, PaintId p, [int size = 1]) {
    final n = max(1, max((x2 - x).abs(), (y2 - y).abs()).ceil());
    for (var i = 0; i <= n; i++) {
      rect(x + (x2 - x) * i / n, y + (y2 - y) * i / n, size, size, p);
    }
  }

  void oval(num x, num y, num w, num h, PaintId p, [num exponent = 2]) {
    for (int j = (y - h).floor(); j <= y + h; j++) {
      for (int i = (x - w).floor(); i <= x + w; i++) {
        if (pow(((i - x) / w).abs(), exponent) +
                pow(((j - y) / h).abs(), exponent) <=
            1.001) {
          dot(i, j, p);
        }
      }
    }
  }

  void box(num x, num y, num w, num h, PaintId p) {
    rect(x + 1, y, w - 2, h, p);
    rect(x, y + 1, w, h - 2, p);
  }

  void star(num x, num y, num r, PaintId p) {
    for (int j = -r.floor(); j <= r; j++) {
      final width = (r * pow(1 - j.abs() / r, 2)).round();
      rect(x - width, y + j, 2 * width + 1, 1, p);
    }
  }

  void dial(int x, int y, int r) {
    oval(x, y, r, r, body);
    oval(x, y, r - 2, r - 2, cream);
    line(x, y, x, y - r + 4, ink);
    line(x, y, x + 3, y + 2, ink);
    dot(x, y, gold);
    dot(x, y - r + 3, accent);
    dot(x - r + 3, y, shade);
    dot(x + r - 3, y, shade);
    dot(x, y + r - 3, shade);
  }

  final a = (u * 4).round(), b = (v * 3).round(), w = 8 + a, h = 7 + b;
  switch (kind) {
    case Motif.mouse:
      // Three-quarter view. Keep the wheel and the button split legible at
      // room scale. The palm rest flares independently of the switch plate.
      if (v > .5) {
        line(11, 9, 9, 7, green);
        rect(5, 7, 5, 1, green);
        rect(4, 6, 1, 1, green);
        rect(3, 4, 1, 2, green);
        rect(4, 3, 1, 1, green);
        rect(5, 2, 4, 1, green);
        rect(9, 3, 2, 1, green);
        rect(11, 4, 2, 1, green);
        rect(13, 5, 4, 1, green);
        rect(17, 4, 2, 1, green);
        line(19, 3, 20, 2, green);
      }
      const edges = [
        (12, 16),
        (10, 18),
        (9, 19),
        (8, 20),
        (7, 21),
        (6, 22),
        (6, 23),
        (6, 24),
        (6, 25),
        (7, 25),
        (8, 26),
        (9, 26),
        (10, 26),
        (11, 26),
        (12, 25),
        (13, 24),
        (14, 23),
        (16, 21),
      ];
      for (final (i, (l, r)) in edges.indexed) {
        final y = 8 + i;
        final flare = (sin(pi * max(0, i - 6) / 11) * (u * 2.5 - .65)).round();
        final start = l - flare, end = r + flare;
        rect(start, y, end - start + 1, 1, body);
        if (i < 7) rect(start, y, i < 2 ? 3 : 2, 1, light);
        if (i >= 7) {
          final rim = min(4, i - 6);
          rect(start, y, rim, 1, shade);
          dot(start + rim - 1, y, ink);
          if (i > 9 && i < 16) dot(start + 1, y, accent);
        }
        if (i >= 13) rect(end - (i - 13), y, i - 12, 1, shade);
        if (i >= 16) rect(start, y, end - start + 1, 1, shade);
      }
      line(11, 9, 16, 14, ink);
      line(9, 18, 13, 16, ink);
      line(14, 16, 20, 10, ink);
      line(8, 14, 10, 12, shine);
      rect(14, 9, 3, 1, light);
      line(11, 10, 13, 12, ink, 3);
      dot(11, 12, body);
      dot(15, 12, body);
      line(12, 11, 14, 13, accent);
      dot(12, 11, shine);
      line(21, 13, 23, 15, light);
      star(20, 19, 2, accent);
      dot(20, 19, shine);
      rect(17, 24, 5, 1, accent);
    case Motif.keyboard:
    case Motif.laptop:
      final laptop = kind == Motif.laptop;
      if (laptop) {
        box(4, 5, 24, 16, ink);
        rect(6, 7, 20, 12, glass);
        line(8, 13, 12, 9, shine, 2);
        line(12, 15, 17, 10, cream);
        star(22, 15, 2, shine);
      }
      final y = laptop ? 20 : 10 - b;
      box(2, y, 28, 27 - y, shade);
      box(2, y, 28, 25 - y, body);
      for (int j = y + 1; j < 23; j += 3) {
        for (int i = 4; i < 28; i += 3) {
          rect(i, j, 2, 2, i == 25 || i == 4 && j == y + 1 ? accent : light);
          rect(i, j + 2, 2, 1, shade);
        }
      }
      rect(11, 23, 10, 2, cream);
    case Motif.remote:
      box(10, 3, 12, 26, shade);
      box(10, 3, 12, 24, body);
      rect(12, 5, 3, 2, accent);
      oval(15.5, 12, 4, 4, ink);
      oval(15.5, 12, 2, 2, light);
      for (int j = 17; j <= 24; j += 3) {
        for (int i = 12; i < 20; i += 3) {
          rect(i, j, 2, 2, j == 17 ? accent : cream);
        }
      }
    case Motif.gamepad:
      box(7, 11, 18, 10, body);
      for (final x in [8, 23]) {
        oval(x, 15, 6, 6, body);
        oval(x, 20, 5, 6, body);
        oval(x, 20, 3, 2, shade);
      }
      rect(7, 11, 2, 7, ink);
      rect(5, 13, 6, 2, ink);
      for (final (x, y) in [(22, 11), (20, 13), (24, 13), (22, 15)]) {
        rect(x, y, 2, 2, y == 13 ? gold : accent);
      }
      rect(14, 14, 4, 1, light);
    case Motif.glasses:
      final height = 6.4 - 2.3 * u;
      final thickness = 1.2 + 1.6 * v;
      final round = 2 + u * 4;
      for (final (x, d) in [(8.5, 1), (22.5, -1)]) {
        line(x - 5 * d, 14, x + 1 * d, 7, shade, 2);
        line(x + 1 * d, 7, x + 4 * d, 8, shade, 2);
        line(x - 4 * d, 13, x + 1 * d, 7, light);
        oval(x, 17, 6.35, height, ink, round);
        oval(x, 17, 6, height - .25, body, round);
        oval(x, 17, 6 - thickness, height - thickness, glass, round);
        final dx = x - 1;
        line(dx - 1, 17, dx + 1, 15, shine);
        dot(dx + 1, 18, cream);
        rect(x - 6 * d - .5, 14, 2, 2, body);
        dot(x - 6 * d, 14, gold);
        rect(x - 2, 17 - height, 4, 1, light);
      }
      rect(14, 15, 4, 2, body);
      rect(15, 15, 2, 1, light);
    case Motif.cup:
      final y = 8 + a;
      oval(23, 17, 6, 6 - u, accent, 2.6);
      oval(23, 17, 3, 3, air);
      line(26, 12, 28, 14, cream);
      box(4, y, 18, 26 - y, body);
      rect(5, 24, 16, 2, shade);
      rect(7, 26, 12, 1, shade);
      rect(18, 13, 4, 10, shade);
      rect(6, y + 3, 2, 19 - y, light);
      oval(12.5, y, 8.8, 2.6, cream);
      oval(12.5, y, 7, 1.6, ink);
      rect(8, y - 1, 8, 1, shade);
      rect(5, y + 2, 16, 1, light);
      if (b > 0) star(13, 18, b + 1, accent);
      if (b == 3) rect(5, 22, 16, 1, accent);
    case Motif.bottle:
    case Motif.jar:
    case Motif.vase:
    case Motif.planter:
      final pot = kind == Motif.planter;
      final neck = kind == Motif.bottle ? 4 : 7;
      final y = pot ? 12 : 10 - b;
      if (pot) {
        line(15, 15, 15, 5, green, 2);
        oval(11, 7, 4, 2, green);
        oval(19, 5, 4, 2, green);
      } else {
        rect(16 - neck, 5, neck * 2, 7, body);
      }
      oval(15.5, 18, w, 10, body, kind == Motif.vase ? 2 : 4);
      rect(10, 26, 12, 2, shade);
      if (!pot) box(15 - neck, 3, neck * 2 + 2, 4, accent);
      if (kind == Motif.jar || kind == Motif.bottle) {
        rect(16 - w, 15, w * 2, 7, cream);
        star(15, 18, 3, accent);
      }
      if (pot) {
        box(3, y, 26, 4, accent);
        rect(9, 4, 14, 8, air);
        line(15, 14, 15, 5, green, 2);
        oval(11, 7, 4, 2, green);
        oval(19, 5, 4, 2, green);
      }
      rect(18 - w, 13, 2, 5, light);
      dot(18 - w, 19, shine);
    case Motif.bowl:
      for (var j = 0; j < 10 + b; j++) {
        final width = (w * sqrt(1 - pow(j / (11 + b), 2))).round();
        rect(16 - width, 12 + j, width * 2, 1, body);
      }
      oval(15.5, 12, w, 3, accent);
      oval(15.5, 12, w - 2, 2, shade);
      rect(11, 22 + b, 10, 1, shade);
      rect(17 - w, 16, 3, 1, light);
    case Motif.kettle:
      oval(23, 16, 6, 7, accent);
      oval(23, 16, 4, 5, air);
      line(10, 18, 3, 10, body, 4);
      rect(2, 9, 6, 2, accent);
      oval(15, 18, w - 1, 9, body);
      oval(15, 10, 7, 3, accent);
      rect(13, 5, 5, 3, accent);
      star(15, 18, b + 2, cream);
    case Motif.camera:
    case Motif.radio:
      final cam = kind == Motif.camera;
      if (cam) {
        box(9, 6, 10, 6, accent);
        rect(22, 7, 4, 3, ink);
      } else {
        line(22, 10, 27 - a, 2, ink, 2);
        box(8, 5, 13, 6, shade);
        rect(10, 7, 9, 4, air);
      }
      box(3, 10 - b, 26, 15 + b, body);
      rect(4, 12, 24, 2, accent);
      final cx = cam ? 16 : 11;
      oval(cx, 17, 6 + u, 6 + u, ink);
      oval(cx, 17, 5, 5, cam ? glass : shade);
      oval(cx, 17, 3, 3, ink);
      dot(cx - 2, 15, shine);
      dot(cx - 1, 15, shine);
      box(22, 10, 5, 3, cream);
      if (!cam) {
        for (int j = 16; j < 23; j += 3) {
          rect(20, j, 6, 1, ink);
        }
      }
    case Motif.phone:
    case Motif.monitor:
      final pc = kind == Motif.monitor;
      final width = pc ? 12 : w - 2, top = pc ? 6 : 3;
      box(16 - width, top, width * 2, pc ? 17 : 26, body);
      rect(18 - width, top + 2, width * 2 - 4, pc ? 12 : 19, glass);
      line(20 - width, top + 7, 23 - width, top + 4, shine, 2);
      line(22 - width, top + 9, 26 - width, top + 5, cream);
      if (pc) {
        rect(14, 23, 4, 3, shade);
        rect(10, 26, 12, 2, body);
      } else {
        rect(14, 26, 4, 1, accent);
      }
    case Motif.book:
      box(16 - w, 4, w * 2, 24, shade);
      rect(17 - w, 23, w * 2 - 1, 4, cream);
      box(16 - w, 4, w * 2, 20, body);
      rect(17 - w, 5, 3, 18, shade);
      rect(22 - w, 8, w * 2 - 8, 6, accent);
      rect(24 - w, 10, w * 2 - 12, 1, cream);
      rect(17 + b, 21, 3, 8, gold);
      dot(18 + b, 28, air);
    case Motif.watch:
      box(11, 2, 10, 28, accent);
      dial(16, 16, w - 1);
    case Motif.clock:
      oval(9, 7, 5, 4, accent);
      oval(23, 7, 5, 4, accent);
      line(11, 22, 8, 27, ink, 2);
      line(20, 22, 23, 27, ink, 2);
      dial(16, 16, w);
    case Motif.satchel:
      oval(16, 12, 6, 8, accent);
      oval(16, 12, 4, 6, air);
      box(16 - w, 10 - b, w * 2, 17 + b, body);
      box(16 - w, 10 - b, w * 2, 9, light);
      box(10, 18, 12, 7, shade);
      rect(14, 16, 4, 4, gold);
    case Motif.headphones:
      oval(16, 16, 12, 12, body);
      oval(16, 16, 9, 10, air);
      rect(2, 18, 28, 11, air);
      for (final x in [4, 21]) {
        box(x, 14, 7, 10 + b, body);
        rect(x + 2, 16, 3, 5, accent);
      }
    case Motif.flower:
      line(15, 12, 15, 28, green, 2);
      oval(11, 22, 5, 2, green);
      oval(20, 25, 5, 2, green);
      for (var i = 0; i < 6 + a; i++) {
        final angle = i * 2 * pi / (6 + a);
        oval(15 + 6 * cos(angle), 12 + 6 * sin(angle), 3 + v, 3 + v, body);
      }
      oval(15, 12, 4, 4, gold);
      rect(13, 10, 3, 2, cream);
    case Motif.apple:
    case Motif.ball:
    case Motif.gem:
      final fruit = kind == Motif.apple;
      oval(15.5, 17, w, 10, body, kind == Motif.gem ? 1.2 : 2.1);
      if (fruit) {
        line(15, 10, 17, 3, ink, 2);
        oval(12, 6, 4, 2, green);
      }
      if (kind == Motif.ball) {
        line(16 - w, 17, 15 + w, 17, accent, 2);
        line(15, 8, 15, 26, accent, 2);
      }
      if (kind == Motif.gem) {
        line(11, 13, 20, 13, accent);
        line(11, 13, 15, 24, light);
      }
      star(11, 14, 2 + b / 2, cream);
    case Motif.leaf:
      for (int i = 0; i < 17; i++) {
        line(7 + i, 23 - i, 7 + i, 23 - i, body, 1);
        oval(
          7 + i,
          23 - i,
          1 + sin(i * pi / 16) * 5,
          1 + sin(i * pi / 16) * 5,
          body,
        );
      }
      line(4, 27, 21, 10, accent, 2);
      line(12, 19, 12, 12, light);
      line(16, 15, 22, 15, light);
    case Motif.mushroom:
      oval(15, 21, 6, 7, cream);
      oval(15, 13, w, 9, body);
      rect(3, 17, 26, 5, air);
      box(10, 16, 11, 9, cream);
      oval(11, 10, 2, 2, accent);
      oval(19, 13, 3, 2, accent);
      rect(7, 14, 2, 2, shine);
    case Motif.shell:
      for (var i = -3; i <= 3; i++) {
        final x = 15 + i * 3.3, y = 10 + i.abs() * 1.5;
        oval(x, y, 4, 5, body);
        line(x - 2, y, 13, 23, body, 5);
        line(x, y, 15, 23, i.isEven ? accent : light, 2);
      }
      box(10, 24, 12, 3, shade);
    case Motif.star:
      for (var i = 0; i < 5; i++) {
        final angle = i * pi * 2 / 5 - pi / 2;
        for (var j = 0; j < 12; j++) {
          oval(
            15 + cos(angle) * j,
            16 + sin(angle) * j,
            5 - j * .34,
            5 - j * .34,
            body,
          );
        }
      }
      star(14, 14, 3, cream);
    case Motif.candle:
      box(10, 11, 12, 16, body);
      oval(16, 11, 6, 2, cream);
      oval(16, 6, 3, 4, gold);
      rect(15, 6, 2, 3, shine);
      rect(12, 13, 2, 9, light);
      rect(18, 12, 2, 4, cream);
    case Motif.lamp:
      rect(14, 15, 4, 12, accent);
      box(8, 25, 16, 3, body);
      oval(16, 16, 5, 4, gold);
      for (var j = 0; j < 13; j++) {
        final x = 10 - (j * (3 + u * 3) / 12).round();
        rect(x, 4 + j, 32 - 2 * x, 1, body);
      }
      rect(5, 16, 22, 2, shade);
      rect(11, 6, 2, 7, light);
    case Motif.pen:
    case Motif.cutlery:
      line(5, 24, 22, 7, body, 4);
      line(6, 24, 22, 8, light);
      if (kind == Motif.pen) {
        line(19, 9, 24, 4, accent, 5);
        line(7, 25, 4, 28, ink, 2);
      } else {
        oval(22, 9, 6, 7, accent);
        oval(22, 9, 4, 5, shade);
        line(18, 8, 21, 5, cream);
      }
    case Motif.envelope:
      box(3, 8, 26, 17, body);
      line(4, 9, 16, 18, accent);
      line(16, 18, 28, 9, accent);
      oval(16, 17, 3, 3, gold);
    case Motif.key:
      line(7, 25, 20, 12, body, 3);
      rect(9, 23, 4, 4, body);
      rect(14, 20, 3, 4, body);
      oval(21, 10, 7, 7, body);
      oval(21, 10, 3, 3, air);
      line(8, 23, 16, 15, light);
    case Motif.boat:
      rect(14, 4, 2, 18, ink);
      for (var j = 0; j < 13; j++) {
        rect(13 - j * .7, 5 + j, 1 + j * .7, 1, accent);
        rect(17, 6 + j, j * .65, 1, cream);
      }
      for (int j = 0; j < 7; j++) {
        rect(3 + j, 20 + j, 26 - 2 * j, 1, body);
      }
      rect(5, 22, 22, 1, light);
    case Motif.umbrella:
      rect(15, 3, 2, 23, accent);
      line(15, 24, 12, 27, accent, 2);
      rect(10, 24, 2, 4, accent);
      oval(15.5, 15, 13, 10, body);
      rect(2, 16, 13, 12, air);
      rect(17, 16, 13, 12, air);
      rect(10, 24, 2, 4, accent);
      rect(11, 27, 5, 2, accent);
      oval(16, 15, 5, 10, light);
      rect(9, 16, 6, 8, air);
      rect(17, 16, 6, 8, air);
    case Motif.heart:
      oval(10, 11, 7, 7, body);
      oval(21, 11, 7, 7, body);
      for (var i = 0; i < 14; i++) {
        rect(3 + i, 13 + i, 26 - i * 2, 1, body);
      }
      star(9, 10, 3, shine);
    case Motif.cat:
      for (int j = 0; j < 9; j++) {
        rect(6, 4 + j, j + 1, 1, body);
        rect(25 - j, 4 + j, j + 1, 1, body);
      }
      oval(15.5, 17, w, 10, body, 2.6);
      rect(10, 15, 2, 3, ink);
      rect(20, 15, 2, 3, ink);
      rect(15, 19, 2, 1, accent);
      rect(7, 19, 4, 1, cream);
      rect(21, 19, 4, 1, cream);
    case Motif.box:
      box(6, 11, 20, 16, body);
      box(4, 7, 24, 6, accent);
      rect(14, 7, 4, 20, cream);
      box(13, 12, 6, 4, gold);
    case Motif.fish:
      for (var i = 0; i < 8; i++) {
        rect(29 - i, 8 + i, 1, 16 - 2 * i, accent);
      }
      oval(13, 16, 10, 6 + v, body);
      rect(8, 13, 2, 2, ink);
      line(15, 14, 18, 16, light);
      line(18, 16, 15, 18, light);
    case Motif.butterfly:
    case Motif.ribbon:
      for (final x in [9, 22]) {
        if (kind == Motif.butterfly) {
          oval(x, 22, 5, 5, accent);
        }
        oval(x, kind == Motif.ribbon ? 16 : 12, 6, h, body);
        oval(x, 14, 3, 3, accent);
        dot(x - 1, 13, cream);
      }
      box(14, 11, 4, kind == Motif.ribbon ? 9 : 14, shade);
    case Motif.ring:
      oval(16, 18, w, 10, body);
      oval(16, 18, w - 3, 7, air);
      oval(16, 8, 6, 5, accent, 1.15);
      star(15, 7, 2, shine);
    case Motif.guitar:
      oval(10, 21, 7, 7, body);
      oval(15, 16, 6, 6, body);
      line(14, 15, 25, 4, shade, 3);
      oval(13, 18, 3, 3, ink);
      line(9, 22, 25, 6, cream);
      box(23, 3, 6, 5, accent);
    case Motif.iceCream:
      for (int i = 0; i < 14; i++) {
        rect(9 + i / 2, 15 + i, 14 - i, 1, gold);
      }
      oval(16, 12, 9, 8, body);
      oval(13, 8, 3, 2, light);
      rect(10, 14, 3, 5, body);
    case Motif.banana:
      oval(15, 15, 12, 11, body);
      oval(11, 10, 12, 12, air);
      rect(23, 5, 3, 5, ink);
      line(11, 24, 17, 24, light);
      line(17, 24, 21, 21, light);
    case Motif.shoe:
      box(4, 9, 11, 14, body);
      box(5, 16, 23, 8, body);
      rect(4, 22, 24, 3, cream);
      line(6, 14, 12, 18, accent, 2);
      line(12, 18, 17, 15, accent, 2);
    case Motif.chair:
      box(6, 4, 20, 12, body);
      rect(8, 14, 3, 14, accent);
      rect(21, 14, 3, 14, accent);
      box(4, 17, 24, 5, body);
      rect(9, 7, 14, 2, light);
    case Motif.hat:
      oval(16, 21, 13, 4, accent);
      oval(16, 15, w - 1, 8, body, 3);
      rect(7, 18, 18, 3, accent);
    case Motif.ghost:
      oval(16, 14, w, 10, body);
      box(16 - w, 13, w * 2, 12, body);
      rect(10, 13, 3, 3, ink);
      rect(19, 13, 3, 3, ink);
      star(16, 20, b + 1, accent);
  }
  return buffer;
}

typedef Sample = (Float32List, List<int>);

// Unlabelled training scenes. Teach the shared decoder how to shade curved
// surfaces, thin joints and inset parts independently of the named motifs.
Uint8List compositeExample(Random random) {
  final parts = Uint8List(cells);
  final count = 2 + random.nextInt(5);
  for (int i = 0; i < count; i++) {
    final cx = i == 0 ? 15 : 6 + random.nextInt(20);
    final cy = i == 0 ? 15 : 6 + random.nextInt(20);
    final angle = random.nextBool() ? 0 : random.nextDouble() * pi;
    final c = cos(angle), s = sin(angle);
    final rx = i == 0 ? 6 + random.nextInt(8) : 2 + random.nextInt(9);
    final ry = i == 0 ? 5 + random.nextInt(8) : 1 + random.nextInt(7);
    final curved = random.nextBool();
    final hollow = random.nextInt(4) == 0;
    final surface = i == 0
        ? body
        : [body, accent, accent, ink, body][random.nextInt(5)];
    for (int y = 2; y < 30; y++) {
      for (int x = 2; x < 30; x++) {
        final u = ((x - cx) * c - (y - cy) * s).abs() / rx;
        final v = ((x - cx) * s + (y - cy) * c).abs() / ry;
        final d = curved ? u * u + v * v : max(u, v);
        if (d <= 1) {
          parts[y * grid + x] = hollow && d < .48 ? air.index : surface.index;
        }
      }
    }
  }
  final painted = Uint8List.fromList(parts);
  for (int k = 0; k < cells; k++) {
    if (parts[k] != body.index) continue;
    bool edge(int delta) => parts[k + delta] != body.index;
    if (edge(1) || edge(grid) || edge(grid + 1) || edge(2 * grid)) {
      painted[k] = shade.index;
    } else if (edge(-grid) ||
        edge(-1) ||
        edge(-grid - 1) ||
        edge(-2 * grid) && edge(-2)) {
      painted[k] = light.index;
    }
  }
  return painted;
}

// Train a second decoder shared across names. Collapse the target artwork
// into coarse regions, discarding highlights and shadows from the input.
// Include irregular crops and small errors in the region boundaries.
Float32List trainPatches() {
  final rng = Random(673);
  final train = <Sample>[], validation = <Sample>[];
  const heldOut = {Motif.headphones, Motif.key, Motif.banana, Motif.ring};
  const d = PatchNet.width, n = PatchNet.inputs, h = PatchNet.hidden;
  const out = PatchNet.outputs, head = PatchNet.head;
  const tones = PatchNet.materials;
  for (final motif in <Motif?>[...Motif.values, null]) {
    final set = heldOut.contains(motif) ? validation : train;
    for (int j = 0; j < (motif == null ? 640 : 16); j++) {
      final art = motif == null
          ? compositeExample(rng)
          : example(motif, rng.nextDouble(), rng.nextDouble());
      final map = Float32List(d * d * PatchNet.channels);
      final target = Uint8List(cells);
      final ox = rng.nextInt(3) - 1, oy = rng.nextInt(3) - 1;
      for (int k = 0; k < cells; k++) {
        final paint = PaintId.values[art[k]];
        if (paint == air) continue;
        final x = k % grid + ox, y = k ~/ grid + oy;
        final index = ((y ~/ 2) * d + x ~/ 2) * PatchNet.channels;
        map[index] += .25;
        map[index + 3] += x.isOdd ? .25 : -.25;
        map[index + 4] += y.isOdd ? .25 : -.25;
        final material = switch (paint) {
          gold || green || glass || cream => accent,
          shine => light,
          _ => paint,
        };
        if (material == accent) map[index + 1] += .25;
        if (material == ink) map[index + 2] += .25;
        target[y * grid + x] = tones.indexOf(material);
      }
      for (int k = 0; k < map.length; k++) {
        if (k % PatchNet.channels < 3 && map[k] > 0 && rng.nextBool()) {
          map[k] = (map[k] + (rng.nextDouble() - .5) * .23).clamp(0.0, 1.0);
        }
      }
      for (int y = 1; y < d - 1; y++) {
        for (int x = 1; x < d - 1; x++) {
          if (map[(y * d + x) * PatchNet.channels] == 0) continue;
          final i = 2 * (y * grid + x);
          set.add((
            PatchNet.features(map, x, y, relief: motif == null ? 1 : 0),
            [target[i], target[i + 1], target[i + grid], target[i + grid + 1]],
          ));
        }
      }
    }
  }
  final w = Float32List(PatchNet.size);
  for (int i = 0; i < w.length; i++) {
    w[i] = (rng.nextDouble() - .5) * .55;
  }
  final net = PatchNet(w);
  final layer = Float32List(h + 1), logits = Float32List(out);
  final gradient = Float32List(h);
  for (final rate in [.017, .009, .005, .002]) {
    train.shuffle(rng);
    for (final (input, labels) in train) {
      net.predict(input, layer, logits);
      gradient.fillRange(0, h, 0);
      for (int p = 0; p < 4; p++) {
        final start = p * tones.length, end = start + tones.length;
        double peak = logits[start], sum = 0;
        for (int k = start; k < end; k++) {
          peak = max(peak, logits[k]);
        }
        for (int k = start; k < end; k++) {
          logits[k] = exp(logits[k] - peak);
          sum += logits[k];
        }
        final label = labels[p];
        for (int k = start; k < end; k++) {
          final loss = logits[k] / sum - (k == start + label ? 1 : 0);
          final delta = rate * loss * (label >= 4 ? 1.9 : 1);
          final offset = head + k * (h + 1);
          for (int a = 0; a < h; a++) {
            gradient[a] += w[offset + a] * delta;
            w[offset + a] -= layer[a] * delta;
          }
          w[offset + h] -= delta;
        }
      }
      for (int a = 0; a < h; a++) {
        if (layer[a] <= 0) continue;
        for (int b = 0; b < n; b++) {
          w[a * n + b] -= gradient[a] * input[b];
        }
      }
    }
  }
  int correct = 0;
  for (final (input, labels) in validation) {
    net.predict(input, layer, logits);
    for (final (p, label) in labels.indexed) {
      final start = p * tones.length;
      var best = 0;
      for (int k = 1; k < tones.length; k++) {
        if (logits[start + k] > logits[start + best]) best = k;
      }
      if (label == best) correct++;
    }
  }
  if (w.any((e) => !e.isFinite)) throw StateError('Invalid patch weights');
  stdout.writeln(
    '${train.length} training patches, ${validation.length} validation patches, held-out material accuracy ${(25 * correct / validation.length).toStringAsFixed(1)}%',
  );
  return w;
}

// Fit all material logits together via ridge regression on Gaussian units.
// Solving the small shared normal equations once keeps training reproducible.
void main() {
  final inputs = [
    for (int i = 0; i < 9; i++)
      for (int j = 0; j < 9; j++) (i / 8, j / 8),
  ];
  final features = [for (final (x, y) in inputs) basis(x, y)];
  final gram = List.generate(units, (_) => Float64List(2 * units));
  for (int i = 0; i < units; i++) {
    gram[i][i] = .035;
    gram[i][i + units] = 1;
    for (final f in features) {
      for (int j = 0; j < units; j++) {
        gram[i][j] += f[i] * f[j];
      }
    }
  }
  for (int i = 0; i < units; i++) {
    final pivot = gram[i][i];
    for (int k = 0; k < 2 * units; k++) {
      gram[i][k] /= pivot;
    }
    for (int j = 0; j < units; j++) {
      if (i == j) continue;
      final s = gram[j][i];
      for (int k = 0; k < 2 * units; k++) {
        gram[j][k] -= s * gram[i][k];
      }
    }
  }
  final output = BytesBuilder(copy: false);
  for (final motif in Motif.values) {
    final w = Float64List(units * stride);
    for (final (n, (u, v)) in inputs.indexed) {
      final target = example(motif, u, v);
      for (var i = 0; i < units; i++) {
        double c = 0;
        for (var j = 0; j < units; j++) {
          c += gram[i][j + units] * features[n][j];
        }
        for (int p = 0; p < cells; p++) {
          w[i * stride + p * inkCount + target[p]] += c;
        }
      }
    }
    final quantized = Int8List(w.length);
    for (var i = 0; i < w.length; i++) {
      quantized[i] = (w[i] * 54).round().clamp(-127, 127);
    }
    output.add(quantized.buffer.asUint8List());
  }
  output.add(trainPatches().buffer.asUint8List());
  final data = zlib.encode(output.takeBytes());
  final file = File('assets/models/nemu-sprites.bin');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(data);
  final model = DrawingModel(Uint8List.fromList(data));
  int correct = 0, total = 0;
  for (final motif in Motif.values) {
    final target = example(motif, .38, .69), pred = model.draw(motif, .38, .69);
    for (int p = 0; p < cells; p++) {
      if (target[p] == 0 && pred[p] == 0) continue;
      total++;
      if (target[p] == pred[p]) correct++;
    }
  }
  stdout.writeln(
    '${inputs.length * Motif.values.length} training samples, ${data.length} bytes, holdout material accuracy ${(100 * correct / total).toStringAsFixed(1)}%',
  );
}
