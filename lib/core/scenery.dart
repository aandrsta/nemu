import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'pixels.dart';

const _white = Color(0xffffffff), _glow = Color(0xff80ffe4);
Paint _pen(Color color, [double? width]) => Paint()
  ..color = color
  ..style = width == null ? PaintingStyle.fill : PaintingStyle.stroke
  ..strokeWidth = width ?? 1;

void _rings(
  Canvas c,
  Offset center,
  double radius,
  Color color, {
  double tilt = 1,
}) {
  c.save();
  c.translate(center.dx, center.dy);
  c.scale(1, tilt);
  final ring = _pen(color, 1);
  for (final k in [.78, 1.0, 1.13]) {
    c.drawCircle(Offset.zero, radius * k, ring);
  }
  for (int i = 0; i < 60; i++) {
    final a = math.pi * i / 30;
    c.drawLine(
      Offset.fromDirection(a, radius * (i % 5 == 0 ? 0.92 : 0.97)),
      Offset.fromDirection(a, radius),
      ring,
    );
  }
  for (int i = 0; i < 3; i++) {
    c.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius * 1.13),
      i * 2.094 + .3,
      .78,
      false,
      _pen(color, 3),
    );
  }
  c.restore();
}

void _sky(Canvas c, Rect rect, bool night) {
  c.drawRect(
    rect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: night
            ? const [Color(0xff192a45), Color(0xff62829e)]
            : const [Color(0xff8da6bb), Color(0xffe6f4f8)],
      ).createShader(rect),
  );
  final random = math.Random(48);
  for (int layer = 0; layer < 2; layer++) {
    double x = -10;
    while (x < rect.width) {
      final w = 7 + random.nextDouble() * 21;
      final h = (.08 + random.nextDouble() * .24) * rect.height;
      final y = rect.bottom - h;
      final tone = night ? const Color(0x6622324a) : const Color(0x55b1c4d2);
      c.drawRect(Rect.fromLTWH(x, y, w, h), _pen(tone));
      if (w > 16) c.drawRect(Rect.fromLTWH(x + 4, y - 5, w - 8, 6), _pen(tone));
      if (layer == 1) {
        for (double j = y + 4; j < rect.bottom; j += 6) {
          c.drawRect(
            Rect.fromLTWH(x + 2, j, w * .44, 1.6),
            _pen(night ? const Color(0x99fff2ad) : const Color(0x60ffffff)),
          );
        }
      }
      x += w + random.nextDouble() * 5;
    }
  }
}

/// Backdrop for the companion, the room and its decoration preview.
class Observatory extends CustomPainter {
  const Observatory({this.hour = 10, this.intro = false});
  final int hour;
  final bool intro;
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(size.width / 390, size.height / 400);
    final night = hour < 5 || hour >= 19;
    _sky(c, const Rect.fromLTWH(0, 0, 390, 251), night);
    final floor = const Rect.fromLTWH(0, 250, 390, 151);
    c.drawRect(
      floor,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: night
              ? const [Color(0xff30465c), Color(0xff54647a)]
              : const [Color(0xffb3c9d1), Color(0xffd2dce2)],
        ).createShader(floor),
    );
    final grid = _pen(const Color(0x60ffffff), .8);
    for (int i = -10; i <= 10; i++) {
      c.drawLine(Offset(195 + i * 23, 250), Offset(195 + i * 67, 400), grid);
    }
    for (int i = 0; i < 9; i++) {
      final y = 250 + i * i * 2.5;
      c.drawLine(Offset(0, y), Offset(390, y), grid);
    }
    final random = math.Random(31);
    for (int i = 0; i < 62; i++) {
      final pos = Offset(random.nextDouble() * 390, random.nextDouble() * 240);
      c.drawCircle(
        pos,
        random.nextDouble() * 1.8,
        _pen(const Color(0x99ffffff)),
      );
    }
    _rings(
      c,
      Offset(195, intro ? 214 : 221),
      intro ? 139 : 162,
      const Color(0x8cffffff),
    );
    final base = Offset(195, intro ? 314 : 301);
    c.drawOval(
      Rect.fromCenter(center: base, width: 340, height: 106),
      _pen(const Color(0x40273c51)),
    );
    c.drawOval(
      Rect.fromCenter(center: base, width: 330, height: 99),
      _pen(const Color(0x94c2e8ef)),
    );
    _rings(c, base, 167, _glow, tilt: .34);
    if (intro) {
      c.translate(188, 312);
      c.scale(7);
      Brush(c).cat(0, 0, 0);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(Observatory old) => old.hour != hour || old.intro != intro;
}

/// Streets are projected from a square grid. Roads, roofs and parks use
/// the same vanishing point. The map is fictional and has no GPS input.
class DistrictMap extends CustomPainter {
  const DistrictMap({required this.selected, this.field = false});
  final int selected;
  final bool field;
  static const sites = [Offset(99, 321), Offset(286, 225), Offset(111, 127)];
  static const points = [
    Offset(72, 175),
    Offset(194, 134),
    Offset(317, 175),
    Offset(78, 327),
    Offset(196, 369),
    Offset(314, 327),
  ];
  Offset project(double u, double v) {
    final z = u + v;
    final zoom = math.exp(z * .21);
    return Offset(181 + (u - v) * 45 * zoom, 48 + 94 * zoom);
  }

  void _block(
    Canvas c,
    double u,
    double v,
    double size,
    double height,
    Color color,
  ) {
    final base = [
      project(u, v),
      project(u + size, v),
      project(u + size, v + size),
      project(u, v + size),
    ];
    final top = [for (final point in base) point - Offset(0, height)];
    void surface(List<Offset> poly, Color tone) =>
        c.drawPath(Path()..addPolygon(poly, true), _pen(tone));
    if (height > 0) {
      surface([base[1], base[2], top[2], top[1]], const Color(0xff91a8b9));
      surface([base[2], base[3], top[3], top[2]], const Color(0xffb2c1cf));
    }
    surface(top, color);
  }

  void _city(Canvas c) {
    final random = math.Random(83);
    c.drawColor(
      field && selected == 2
          ? const Color(0xff8594b2)
          : const Color(0xffbacbd4),
      BlendMode.srcOver,
    );
    for (int z = -10; z <= 8; z++) {
      for (int i = -15; i <= 15; i++) {
        final u = i.toDouble(), v = (z - i).toDouble();
        final origin = project(u, v);
        if (origin.dx < -170 || origin.dx > 560) continue;
        final park = random.nextInt(field && selected == 0 ? 2 : 5) == 0;
        _block(
          c,
          u + .043,
          v + .043,
          .914,
          0,
          park ? const Color(0xff95d6c5) : const Color(0xffd4dfe4),
        );
        final zoom = math.exp(z * .21);
        if (park) {
          for (int j = 0; j < 6; j++) {
            final p = project(
              u + .24 + random.nextDouble() * .54,
              v + .23 + random.nextDouble() * .56,
            );
            c.drawOval(
              Rect.fromCenter(center: p, width: 7 * zoom, height: 4 * zoom),
              _pen(const Color(0x44446670)),
            );
            c.drawCircle(
              p - Offset(0, 3 * zoom),
              3.3 * zoom,
              _pen(const Color(0xff63b09e)),
            );
            c.drawCircle(
              p - Offset(.6 * zoom, 4 * zoom),
              2.4 * zoom,
              _pen(const Color(0xff7fc6ad)),
            );
          }
        } else {
          for (final (du, dv) in [
            (.12, .12),
            (.54, .12),
            (.12, .54),
            (.54, .54),
          ]) {
            if (random.nextDouble() < .3) continue;
            _block(
              c,
              u + du,
              v + dv,
              .31,
              zoom * (2 + random.nextDouble() * 10),
              const Color(0xffedf1f4),
            );
          }
        }
      }
    }
    final river = Path()
      ..moveTo(402, 84)
      ..cubicTo(188, 122, 418, 254, 181, 299)
      ..cubicTo(88, 317, 221, 399, 89, 470);
    final width = field && selected == 1 ? 66.0 : 34.0;
    c.drawPath(river, _pen(const Color(0xffeff9fd), width + 7));
    c.drawPath(river, _pen(const Color(0xff68b9d2), width));
    c.drawPath(river, _pen(const Color(0xff80cbe0), width - 8));
    for (final (p, q) in [
      (const Offset(269, 156), const Offset(389, 191)),
      (const Offset(110, 362), const Offset(231, 339)),
    ]) {
      c.drawLine(p, q, _pen(const Color(0xff90a9b7), 16));
      c.drawLine(p, q, _pen(const Color(0xfff9feff), 11));
      c.drawLine(p, q, _pen(const Color(0xffb8cbd4), 2));
    }
    final night = field && selected == 2;
    if (night) c.drawColor(const Color(0x9940456d), BlendMode.srcOver);
    _sky(c, const Rect.fromLTWH(0, 0, 390, 76), night);
    const fog = Rect.fromLTWH(0, 75, 390, 55);
    c.drawRect(
      fog,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            night ? const Color(0xff576886) : const Color(0xffd1e5ef),
            const Color(0x00e0eff7),
          ],
        ).createShader(fog),
    );
  }

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(size.width / 390, size.height / 450);
    _city(c);
    // Only the terrain adapts to the viewport. Keep markers and sprites square.
    final ratio = (size.width / 390).clamp(.8, 1.3) / (size.height / 450);
    final avatar = field ? const Offset(195, 252) : const Offset(206, 395);
    final route = Path()..moveTo(avatar.dx, avatar.dy);
    if (field) {
      route
        ..lineTo(72, 175)
        ..lineTo(194, 134)
        ..lineTo(317, 175)
        ..lineTo(314, 327)
        ..lineTo(196, 369)
        ..lineTo(78, 327)
        ..close();
    } else {
      route
        ..quadraticBezierTo(155, 385, 99, 321)
        ..cubicTo(68, 244, 262, 300, 286, 225)
        ..cubicTo(301, 172, 176, 174, 111, 127);
    }
    c.drawPath(route, _pen(const Color(0x77516d80), 6));
    c.drawPath(route, _pen(const Color(0xeaffffff), 3));
    for (final part in route.computeMetrics()) {
      for (double d = 0; d < part.length; d += 12) {
        c.drawOval(
          Rect.fromCenter(
            center: part.getTangentForOffset(d)!.position,
            width: 5,
            height: 5 * ratio,
          ),
          _pen(const Color(0xff168889)),
        );
      }
    }
    if (!field) {
      for (final (i, p) in sites.indexed) {
        c.save();
        c.translate(0, p.dy);
        c.scale(1, ratio);
        c.translate(0, -p.dy);
        final active = i == selected;
        final glow = active ? _glow : _white;
        c.drawOval(
          Rect.fromCenter(center: p, width: 80, height: 27),
          _pen(const Color(0x6b25435c)),
        );
        _rings(c, p, active ? 44 : 30, glow, tilt: .42);
        c.drawLine(p, p - const Offset(0, 29), _pen(glow, 4));
        if (active) {
          c.drawCircle(
            p - const Offset(0, 45),
            35,
            _pen(const Color(0x5269ffdd)),
          );
        }
        c.restore();
      }
    }
    c.translate(avatar.dx, avatar.dy);
    c.scale(1, size.width / 390 / (size.height / 450));
    c.translate(-avatar.dx, -avatar.dy);
    _rings(c, avatar, field ? 58 : 54, _white, tilt: .47);
    c.drawOval(
      Rect.fromCenter(center: avatar, width: 70, height: 27),
      _pen(const Color(0xb575f8e2)),
    );
    c.translate(avatar.dx - 4, avatar.dy - 3);
    c.scale(field ? 3.4 : 2.7);
    Brush(c).cat(0, 0, 0);
    c.restore();
  }

  @override
  bool shouldRepaint(DistrictMap old) =>
      old.selected != selected || old.field != field;
}
