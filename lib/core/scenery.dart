import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'illustration.dart';
import 'palette.dart';

const _white = Color(0xffffffff);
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

void _sky(Art a, Daylight light) {
  a.wash(
    Path()..addRect(const Rect.fromLTWH(0, 0, 390, 260)),
    light.zenith,
    light.horizon,
  );
  a.glow(301, 137, 96, 0x99fff4c2);
  a.oval(301, 137, 38, 38, 0xfffffbdb);
  if (light == Daylight.night) a.oval(313, 125, 33, 33, 0xff69507c);
  for (final (x, y) in [
    (24.0, 122.0),
    (58.0, 171.0),
    (109.0, 103.0),
    (278.0, 85.0),
    (352.0, 201.0),
    (335.0, 73.0),
    (154.0, 152.0),
  ]) {
    a.star(x, y, 5, 0xeaffffed);
  }
  a.path(
    Path()
      ..moveTo(0, 212)
      ..quadraticBezierTo(38, 156, 140, 212)
      ..quadraticBezierTo(290, 145, 390, 200)
      ..lineTo(390, 261)
      ..lineTo(0, 261),
    0x44385958,
  );
  for (final (x, w, h) in [
    (0.0, 24.0, 92.0),
    (26.0, 31.0, 67.0),
    (63.0, 18.0, 108.0),
    (84.0, 34.0, 78.0),
    (139.0, 33.0, 62.0),
    (218.0, 21.0, 84.0),
    (265.0, 32.0, 68.0),
    (307.0, 17.0, 95.0),
    (333.0, 31.0, 72.0),
    (370.0, 25.0, 117.0),
  ]) {
    a.box(x, 260 - h, w, h + 15, 9, 0x77343a42);
    a.line(x + 5, 274 - h, x + 5, 255, 0xa9ffffda, 1.4);
    a.line(x + 9, 274 - h, x + 9, 255, 0x66ffffff, 1.2);
  }
}

class Observatory extends CustomPainter {
  const Observatory({this.hour = 10, this.intro = false});
  final int hour;
  final bool intro;
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(size.width / 390, size.height / 400);
    final a = Art(c);
    final light = Daylight.at(hour);
    _sky(a, light);
    a.wash(
      Path()..addRect(const Rect.fromLTWH(0, 250, 390, 150)),
      light.ink,
      0xff626872,
    );
    for (final x in [-185.0, -10.0, 94.0, 296.0, 400.0, 575.0]) {
      a.line(195 + (x - 195) * .22, 250, x, 400, 0x33979ea7, 1);
    }
    for (final y in [257.0, 270.0, 296.0, 343.0]) {
      a.line(0, y, 390, y, 0x44979ea7, 1);
    }
    a.glow(195, 257, 160, light.beam(96));
    if (intro) {
      _rings(c, const Offset(195, 213), 118, const Color(0x99ffffff), tilt: 1);
      a.oval(195, 315, 145, 40, light.ink);
      a.oval(195, 310, 142, 36, light.beam(85));
      _rings(c, const Offset(195, 310), 146, Color(light.neon), tilt: .26);
      c.translate(184, 305);
      c.scale(9.4);
      a.cat();
    } else {
      _rings(c, const Offset(195, 298), 172, Color(light.beam(160)), tilt: .38);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(Observatory old) => old.hour != hour || old.intro != intro;
}

/// Fixed landmarks in the fictional atlas. Independent of the GPS map.
class DistrictMap extends CustomPainter {
  const DistrictMap({
    required this.selected,
    this.field = false,
    this.hour = 10,
  });
  final int selected, hour;
  final bool field;
  static const sites = [Offset(99, 321), Offset(286, 225), Offset(111, 143)];
  static const points = [
    Offset(72, 175),
    Offset(194, 134),
    Offset(317, 175),
    Offset(78, 327),
    Offset(196, 369),
    Offset(314, 327),
  ];
  void _city(Canvas c) {
    final a = Art(c);
    final light = Daylight.at(hour);
    final garden = field && selected == 0,
        bay = field && selected == 1,
        town = field && selected == 2;
    final land = town
        ? 0xffb8b6c0
        : bay
        ? 0xffe1daca
        : garden
        ? 0xff96dabc
        : 0xffc5dcd4;
    final forest = town
        ? 0xff895874
        : bay
        ? 0xff47aa9a
        : 0xff379f7d;
    _sky(a, light);
    a.wash(
      Path()
        ..moveTo(0, 93)
        ..quadraticBezierTo(192, 54, 390, 95)
        ..lineTo(390, 450)
        ..lineTo(0, 450),
      land,
      town
          ? 0xff716a80
          : bay
          ? 0xffbfae99
          : garden
          ? 0xff60b79a
          : 0xff8fbcb2,
    );
    // The skyline sits behind a line of low hills along the horizon.
    a.glow(285, 48, 57, 0xaafff8cc);
    a.oval(285, 48, 20, 20, 0xfffff5cb);
    if (light == Daylight.night) a.oval(291, 42, 17, 17, 0xff6b507c);
    a.path(
      Path()
        ..moveTo(0, 60)
        ..quadraticBezierTo(48, 19, 144, 65)
        ..cubicTo(204, 48, 273, 85, 390, 36)
        ..lineTo(390, 98)
        ..quadraticBezierTo(210, 67, 0, 95),
      0x66307272,
    );
    a.path(
      Path()
        ..moveTo(0, 66)
        ..cubicTo(158, 100, 180, 32, 390, 83)
        ..lineTo(390, 107)
        ..quadraticBezierTo(220, 69, 0, 112),
      0x55406e62,
    );
    // The two banks and bridges follow a fixed course through all three regions.
    final river = Path()
      ..moveTo(435, 99)
      ..cubicTo(204, 106, 403, 224, 192, 281)
      ..cubicTo(95, 310, 227, 386, 61, 478);
    final width = bay
        ? 123.0
        : garden
        ? 32.0
        : 69.0;
    a.path(river, 0xffdce1da, width + 18);
    a.path(river, 0xff41899a, width + 4);
    a.path(river, 0xff75cfd6, width - 5);
    a.path(river, 0x774db8cf, width * .55);
    for (final (x, y) in [
      (343.0, 122.0),
      (305.0, 151.0),
      (238.0, 253.0),
      (191.0, 281.0),
      (163.0, 339.0),
      (109.0, 439.0),
    ]) {
      a.line(x - 11, y, x + 12, y, 0xaaffffff, 1.4);
      a.line(x - 3, y + 4, x + 17, y + 4, 0x8affffff, 1);
    }
    void road(Path p, double width) {
      a.path(p, 0x5020484a, width + 4);
      a.path(p, 0xfff9fafc, width + 1);
      a.path(p, 0xffb2bac2, width - 4);
      a.path(p, 0xcaffffed, 1);
    }

    road(
      Path()
        ..moveTo(-10, 202)
        ..cubicTo(96, 124, 189, 224, 288, 184)
        ..lineTo(410, 159),
      12,
    );
    road(
      Path()
        ..moveTo(19, 470)
        ..cubicTo(91, 350, 27, 261, 150, 203)
        ..quadraticBezierTo(222, 164, 221, 85),
      10,
    );
    a.oval(221, 85, 15, 6, 0xff35575d);
    a.oval(221, 83, 15, 6, 0xffbdf8df);
    a.oval(221, 83, 9, 3, 0xff409789);
    a.line(221, 83, 221, 49, 0xff35575d, 3);
    a.glow(221, 51, 19, 0xffffde8f);
    a.star(221, 51, 7, 0xffffffde);
    road(
      Path()
        ..moveTo(-20, 305)
        ..quadraticBezierTo(116, 417, 222, 356)
        ..quadraticBezierTo(312, 301, 402, 376),
      17,
    );
    road(
      Path()
        ..moveTo(297, 458)
        ..quadraticBezierTo(338, 344, 405, 300),
      13,
    );
    // Lighthouse district with warm window strips.
    void tower(double x, double y, double w, double h) {
      a.oval(x + w * .65, y, w * .75, w * .25, 0x33224242);
      a.box(x, y - h, w, h, w * .28, 0xff4e505f);
      a.wash(
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y - h, w * .72, h),
            Radius.circular(w * .27),
          ),
        ),
        0xffc8cad4,
        0xff6c7183,
      );
      a.oval(x + w / 2, y - h + 4, w / 2, 5, 0xffebedf1);
      a.line(x + w * .23, y - h + 13, x + w * .23, y - 6, 0xffffd68c, 2);
      a.line(x + w * .49, y - h + 13, x + w * .49, y - 6, 0xffbbf3ff, 1.7);
    }

    if (!garden && !bay) {
      for (final (x, y, w, h) in [
        (0.0, 121.0, 24.0, 43.0),
        (27.0, 130.0, 21.0, 72.0),
        (54.0, 117.0, 20.0, 40.0),
        (147.0, 110.0, 15.0, 47.0),
        (164.0, 134.0, 26.0, 48.0),
        (192.0, 115.0, 14.0, 54.0),
        (233.0, 118.0, 24.0, 37.0),
      ]) {
        tower(x, y, w, h);
      }
    }
    if (town) {
      tower(4, 335, 39, 102);
      tower(40, 347, 23, 56);
      tower(268, 310, 37, 75);
      tower(331, 285, 42, 113);
      tower(356, 427, 38, 77);
      tower(18, 444, 50, 83);
    }
    void grove(double x, double y, double size) {
      c.save();
      c.translate(x, y);
      c.scale(size);
      a.oval(4, 1, 31, 11, 0x33104846);
      for (final (u, v, h) in [
        (-13.0, 0.0, 17.0),
        (4.0, -4.0, 26.0),
        (18.0, 4.0, 15.0),
      ]) {
        a.line(u, v - h, u, v, 0xff345f57, 3.6);
        a.oval(u, v - h, h * .56, h * .81, forest);
        a.oval(u - 2, v - h - 4, h * .45, h * .58, 0xff72c39c);
        a.oval(u - h * .17, v - h * 1.43, h * .18, h * .13, 0xffbcf3bb);
      }
      c.restore();
    }

    if (!town) {
      for (final (x, y, k) in [
        (11.0, 264.0, 1.3),
        (85.0, 215.0, .69),
        (138.0, 247.0, .8),
        if (!bay) (252.0, 170.0, .55),
        (368.0, 307.0, 1.4),
        (271.0, 324.0, .85),
        (16.0, 409.0, 1.35),
        (361.0, 438.0, 1.6),
      ]) {
        grove(x, y, k);
      }
    }
    if (garden) {
      grove(170, 109, .9);
      grove(46, 144, 1.2);
      grove(254, 120, .75);
    }
    if (!town) a.item(5, const Rect.fromLTWH(320, 110, 37, 35));
    if (bay) {
      a.item(4, const Rect.fromLTWH(32, 109, 20, 18));
      a.item(7, const Rect.fromLTWH(97, 226, 24, 22));
      a.item(4, const Rect.fromLTWH(272, 403, 22, 19));
    } else if (!garden) {
      a.line(24, 131, 24, 154, 0xff5c355e, 2);
      a.item(8, const Rect.fromLTWH(15, 122, 17, 22));
    }
    for (final (x, y) in [
      (33.0, 297.0),
      (358.0, 343.0),
      (127.0, 385.0),
      (92.0, 414.0),
      (254.0, 295.0),
    ]) {
      a.star(x, y, 6, 0xfffff3ae);
      a.star(x + 9, y + 6, 3, 0xffffffff);
    }
    if (light == Daylight.night || light == Daylight.sunset) {
      c.drawColor(
        light == Daylight.night
            ? const Color(0x79332250)
            : const Color(0x41e86d4d),
        BlendMode.srcOver,
      );
    }
  }

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(size.width / 390, size.height / 450);
    _city(c);
    // Only the terrain adapts to the viewport. Keep markers and the companion square.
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
        ..cubicTo(301, 172, 176, 174, 111, 143);
    }
    c.drawPath(route, _pen(const Color(0xee363c44), 6));
    final light = Daylight.at(hour);
    c.drawPath(route, _pen(Color(light.neon), 3));
    for (final part in route.computeMetrics()) {
      for (double d = 0; d < part.length; d += 12) {
        c.drawOval(
          Rect.fromCenter(
            center: part.getTangentForOffset(d)!.position,
            width: 5,
            height: 5 * ratio,
          ),
          _pen(const Color(0xff383e48)),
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
        final glow = active ? Color(light.neon) : _white;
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
            _pen(Color(light.beam(92))),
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
      _pen(Color(light.beam(200))),
    );
    c.translate(avatar.dx - 4, avatar.dy - 3);
    c.scale(field ? 3.4 : 2.7);
    Art(c).cat();
    c.restore();
  }

  @override
  bool shouldRepaint(DistrictMap old) =>
      old.hour != hour || old.selected != selected || old.field != field;
}
