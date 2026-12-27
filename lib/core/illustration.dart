import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Small drawing primitives. All coordinates are in the illustration's own view box.
class Art {
  Art(this.c);
  final Canvas c;
  Paint paint(int color, [double? width]) => Paint()
    ..color = Color(color)
    ..style = width == null ? PaintingStyle.fill : PaintingStyle.stroke
    ..strokeWidth = width ?? 1
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  void path(Path p, int color, [double? width]) =>
      c.drawPath(p, paint(color, width));
  void line(double x, double y, double u, double v, int color, double width) =>
      c.drawLine(Offset(x, y), Offset(u, v), paint(color, width));
  void oval(
    double x,
    double y,
    double rx,
    double ry,
    int color, [
    double? width,
  ]) => c.drawOval(
    Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
    paint(color, width),
  );
  void box(
    double x,
    double y,
    double w,
    double h,
    double r,
    int color, [
    double? width,
  ]) => c.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
    paint(color, width),
  );
  void wash(Path p, int a, int b) => c.drawPath(
    p,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(a), Color(b)],
      ).createShader(p.getBounds()),
  );
  void glow(double x, double y, double radius, int color) {
    final area = Rect.fromCircle(center: Offset(x, y), radius: radius);
    c.drawOval(
      area,
      Paint()
        ..shader = RadialGradient(
          colors: [Color(color), Color(color & 0xffffff)],
        ).createShader(area),
    );
  }

  void star(double x, double y, double size, int color) {
    c.save();
    c.translate(x, y);
    c.scale(size);
    path(
      Path()
        ..moveTo(0, -1)
        ..quadraticBezierTo(.08, -.1, .8, 0)
        ..quadraticBezierTo(.08, .1, 0, 1)
        ..quadraticBezierTo(-.08, .1, -.8, 0)
        ..quadraticBezierTo(-.08, -.1, 0, -1),
      color,
    );
    c.restore();
  }

  /// Mochi's feet sit at the origin, so every surface shares a baseline.
  void cat({
    double phase = 0,
    bool sleep = false,
    bool happy = false,
    bool walking = false,
  }) {
    const ink = 0xff232844, cream = 0xfffff8e5, orange = 0xffffaa50;
    final swing = math.sin(phase * math.pi * 2);
    oval(1, .4, 10, 1.75, 0x66031934);
    final tip = -8 + swing * 1.25;
    final tail = Path()
      ..moveTo(4, -2)
      ..cubicTo(10, 0, 13, -3, 11.7, tip);
    path(tail, ink, 4.25);
    path(tail, orange, 3.55);
    line(11.7, tip, 11.95, tip + 1.3, cream, 3.52);
    line(10.6, -3.85, 12.8, -4.6, 0xffe87a39, .8);
    final body = Path()
      ..moveTo(-5, -6)
      ..cubicTo(-8, .4, -3, -.15, 0, -.15)
      ..cubicTo(4, -.15, 8, .4, 5, -6)
      ..close();
    path(body, ink, .85);
    wash(body, orange, cream);
    oval(0, -2.8, 3.9, 2.55, cream);
    for (final sign in [-1.0, 1.0]) {
      final step = walking ? math.sin(phase * math.pi * 16) * .48 * sign : 0.0;
      oval(sign * 3.45, -.65 + step, 1.92, 1.1, ink);
      oval(sign * 3.45, -.78 + step, 1.64, .92, cream);
    }
    c.save();
    c.translate(0, (sleep ? 1.7 : 0) + swing * .22);
    if (happy) c.rotate(-.065);
    final head = Path()
      ..moveTo(-7.7, -11.3)
      ..cubicTo(-7.85, -18.8, -7.4, -19, -3.28, -15.15)
      ..quadraticBezierTo(0, -15.95, 3.28, -15.15)
      ..cubicTo(7.4, -19, 7.85, -18.8, 7.7, -11.3)
      ..cubicTo(10, -5, 5.1, -4.04, 0, -4.04)
      ..cubicTo(-5.1, -4.04, -10, -5, -7.7, -11.3)
      ..close();
    path(head, ink, .8);
    wash(head, 0xffffd577, 0xffff994a);
    c.save();
    c.clipPath(head);
    path(
      Path()
        ..moveTo(-9, -8.5)
        ..cubicTo(-2.3, -8.8, -2.4, -12.4, 0, -12.4)
        ..cubicTo(2.4, -12.4, 2.3, -8.8, 9, -8.5)
        ..lineTo(9, -3)
        ..lineTo(-9, -3)
        ..close(),
      cream,
    );
    for (final x in [-1.6, 0.0, 1.6]) {
      line(x, -15.7, x * .84, x == 0 ? -13.6 : -14.2, 0xffe5803f, .92);
    }
    c.restore();
    for (final sign in [-1.0, 1.0]) {
      c.save();
      c.scale(sign, 1);
      path(
        Path()
          ..moveTo(4.6, -14.37)
          ..quadraticBezierTo(7, -17.4, 6.74, -12.8)
          ..close(),
        0xffff8175,
      );
      oval(5.3, -7.64, 1.13, .48, 0xfffe9a88);
      if (sleep || happy || (phase > .69 && phase < .72)) {
        path(
          Path()
            ..moveTo(2.7, -9.13)
            ..quadraticBezierTo(3.63, happy ? -10.62 : -8.22, 4.65, -9.13),
          ink,
          .62,
        );
      } else {
        oval(3.65, -9.56, 1.02, 1.44, ink);
        oval(3.39, -10.11, .39, .42, 0xffffffff);
        oval(3.93, -9, .24, .2, 0xff7ae5e5);
      }
      path(
        Path()
          ..moveTo(0, -8.14)
          ..quadraticBezierTo(.28, -7.15, 1.12, -7.9),
        ink,
        .35,
      );
      line(7, -8.2, 8.86, -8.68, ink, .24);
      line(7, -7.6, 8.67, -7.3, ink, .24);
      c.restore();
    }
    oval(0, -8.45, .51, .32, ink);
    path(
      Path()
        ..moveTo(-5.1, -4.42)
        ..quadraticBezierTo(0, -2.99, 5.1, -4.42),
      ink,
      1.52,
    );
    path(
      Path()
        ..moveTo(-5, -4.42)
        ..quadraticBezierTo(0, -2.99, 5, -4.42),
      0xff19bfae,
      .95,
    );
    oval(0, -3.34, 1.39, 1.39, ink);
    oval(0, -3.34, 1.04, 1.04, 0xff56f5db);
    star(0, -3.34, .85, ink);
    if (happy) {
      path(
        Path()
          ..moveTo(0, -19.4)
          ..cubicTo(-6, -23.9, -1.25, -25, 0, -22.86)
          ..cubicTo(1.25, -25, 6, -23.9, 0, -19.4),
        0xffff7382,
      );
    } else if (sleep) {
      path(
        Path()
          ..moveTo(7, -23)
          ..lineTo(10, -23)
          ..lineTo(7, -20)
          ..lineTo(10, -20),
        cream,
        .65,
      );
    }
    c.restore();
  }

  /// Each collectible has its own hand-drawn 24 × 24 artboard.
  void item(int id, Rect bounds) {
    c.save();
    c.translate(bounds.left, bounds.top);
    c.scale(bounds.width / 24, bounds.height / 24);
    const cream = 0xfffff3cb,
        gold = 0xffffbf4e,
        green = 0xff59ecc0,
        navy = 0xff14304b,
        red = 0xffff7664,
        cyan = 0xff73e6ff;
    switch (id) {
      case 0:
      case 2:
        line(12, 18, 12, 7, green, 1.6);
        for (final d in [-1.0, 1.0]) {
          c.save();
          c.translate(12, 16);
          c.scale(d, 1);
          path(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(0, -6, 8, -6)
              ..quadraticBezierTo(6, 0, 0, 0),
            green,
          );
          if (id == 2) {
            path(
              Path()
                ..moveTo(0, 0)
                ..quadraticBezierTo(0, -11, 7, -14)
                ..quadraticBezierTo(9, -7, 0, 0),
              0xff22b396,
            );
            path(
              Path()
                ..moveTo(0, 0)
                ..quadraticBezierTo(-2, -14, 1, -16)
                ..quadraticBezierTo(5, -10, 0, 0),
              green,
            );
          }
          c.restore();
        }
        if (id == 0) {
          c.save();
          c.translate(12, 6.5);
          for (int i = 0; i < 8; i++) {
            oval(0, -3.65, 2.05, 2.86, gold);
            c.rotate(math.pi / 4);
          }
          oval(0, 0, 3.2, 3.2, 0xffa74a32);
          oval(-.7, -.8, 1, 1, red);
          c.restore();
        }
        wash(
          Path()
            ..moveTo(5, 16)
            ..lineTo(19, 16)
            ..lineTo(17, 23.6)
            ..lineTo(7, 23.6)
            ..close(),
          red,
          0xffcc5263,
        );
        box(4, 15, 16, 2.55, 1.2, cream);
      case 1:
        box(8, 10, 8, 14, 3.8, cream);
        wash(
          Path()
            ..moveTo(1, 12)
            ..cubicTo(1, -3, 23, -3, 23, 12)
            ..quadraticBezierTo(12, 16, 1, 12),
          0xffffa271,
          0xffec4561,
        );
        oval(7, 8, 2, 2, cream);
        oval(13, 4, 1.6, 1.6, cream);
        oval(17, 9, 2.5, 2.5, cream);
      case 3:
        box(0, 0, 24, 24, 2, gold);
        box(1.5, 2, 21, 20, 1, cyan);
        oval(16, 8, 3, 3, cream);
        path(
          Path()
            ..moveTo(1.5, 15)
            ..lineTo(8, 8)
            ..lineTo(18, 22)
            ..lineTo(1.5, 22),
          0xff239e97,
        );
        path(
          Path()
            ..moveTo(3, 22)
            ..lineTo(18, 12)
            ..lineTo(22.5, 17)
            ..lineTo(22.5, 22),
          green,
        );
      case 4:
        for (int j = -2; j <= 2; j++) {
          c.save();
          c.translate(12, 20);
          c.rotate(j * .53);
          oval(0, -9, 4, 9, 0xffffc2cb);
          oval(0, -8, 2.3, 8, 0xffeb829f);
          c.restore();
        }
        oval(12, 18, 5, 5, cream);
        oval(11, 16, 2, 2, 0xffffffff);
      case 5:
        line(12, 2, 12, 19, gold, 1.5);
        path(
          Path()
            ..moveTo(10, 2)
            ..lineTo(10, 15)
            ..lineTo(1, 15)
            ..close(),
          cream,
        );
        path(
          Path()
            ..moveTo(14, 5)
            ..lineTo(14, 15)
            ..lineTo(22, 15)
            ..close(),
          cyan,
        );
        path(
          Path()
            ..moveTo(0, 17)
            ..lineTo(24, 17)
            ..lineTo(19, 23)
            ..lineTo(5, 23)
            ..close(),
          red,
        );
        line(3, 18, 21, 18, gold, 1.5);
      case 6:
        box(1, 1, 22, 22, 4, gold);
        box(2, 2, 20, 20, 3, 0xffb75d41);
        for (final x in [5.0, 19.0]) {
          line(x, 2, x, 22, gold, 2);
        }
        line(1, 11, 23, 11, navy, 2);
        box(9, 9, 6, 6, 1, gold);
        oval(12, 12, 1.1, 1.3, navy);
      case 7:
        final p = Path();
        for (int j = 0; j < 10; j++) {
          final v =
              const Offset(12, 12) +
              Offset.fromDirection(
                -math.pi / 2 + j * math.pi / 5,
                j.isEven ? 10 : 4.75,
              );
          if (j == 0) {
            p.moveTo(v.dx, v.dy);
          } else {
            p.lineTo(v.dx, v.dy);
          }
        }
        p.close();
        path(p, red, 3.8);
        wash(p, gold, red);
        star(12, 12, 4, cream);
      case 8:
        box(4, 4, 16, 19, 5, 0xff24809b);
        box(5, 5, 14, 17, 4, 0xff14597a);
        box(6, 1, 12, 4, 2, gold);
        glow(11, 13, 11, 0xafffc343);
        star(10, 14, 4, cream);
        star(15, 9, 2.6, gold);
        star(15, 18, 2, gold);
        line(7, 8, 7, 11, cyan, 1);
      case 9:
        for (final x in [5.0, 19.0]) {
          line(12, 12, x, 22, gold, 2);
          oval(x, 5, 4, 3.7, red);
        }
        oval(12, 13, 10, 10, gold);
        oval(12, 13, 8.4, 8.4, cream);
        path(
          Path()
            ..moveTo(12, 7)
            ..lineTo(12, 13)
            ..lineTo(16, 15),
          navy,
          1.7,
        );
      case 10:
        line(7, 9, 20, 1, cream, 1.3);
        box(1, 7, 22, 16, 3, red);
        box(3, 9, 18, 3, 1, cream);
        oval(8, 17, 4, 4, navy);
        oval(8, 17, 2, 2, 0xff477693);
        oval(17, 17, 2.7, 2.7, gold);
      case 11:
        path(
          Path()
            ..moveTo(15, 1)
            ..cubicTo(-5, -1, -1, 31, 21, 19)
            ..cubicTo(10, 20, 6, 8, 15, 1),
          gold,
        );
        star(18, 10, 4, cream);
        star(22, 4, 2, cyan);
    }
    c.restore();
  }
}
