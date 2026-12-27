import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';

import 'catalog.dart';
import '../features/scan/scan_art.dart';
import 'room_layout.dart';
import 'illustration.dart';
import 'palette.dart';
export 'room_layout.dart';

Widget keepsakeArt(Keepsake item, {double size = 46}) => item.png == null
    ? Toy(item.item, size: size)
    : ScanArt(item.scan!, item.png!, size: size);

Rect artBounds(Keepsake item) {
  if (item.scan == null) return RoomLayout.bounds(item.item);
  final foot = RoomLayout.feet[item.slot];
  final side = const [19.0, 22.0, 21.0, 22.0][item.slot];
  return Rect.fromLTWH(
    foot.dx - side / 2,
    foot.dy - side + (item.slot == 3 ? 11 : 1),
    side,
    side,
  );
}

class Toy extends StatelessWidget {
  const Toy(this.id, {super.key, this.size = 48});
  final int id;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: items[id],
    image: true,
    child: CustomPaint(size: Size.square(size), painter: _ToyPainter(id)),
  );
}

class _ToyPainter extends CustomPainter {
  _ToyPainter(this.id);
  final int id;
  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * .84;
    Art(canvas).item(
      id,
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: side,
        height: side,
      ),
    );
  }

  @override
  bool shouldRepaint(_ToyPainter old) => old.id != id;
}

class RoomPainter extends CustomPainter {
  RoomPainter(this.hour, this.objects);
  final int hour;
  final List<int?> objects;
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 180, size.height / 144);
    final a = Art(c);
    final light = Daylight.at(hour), night = light == Daylight.night;
    final frame = light.ink;
    const ivory = 0xfff7f9fb;
    final glass = light.neon;
    final steel = titanium.toARGB32();
    final rim = silver.toARGB32();
    // Bevelled cabin walls frame the window and the display shelves.
    final hull = Path()
      ..moveTo(2, 86)
      ..lineTo(2, 46)
      ..lineTo(30, 10)
      ..lineTo(150, 10)
      ..lineTo(178, 46)
      ..lineTo(178, 86)
      ..lineTo(142, 134)
      ..lineTo(38, 134)
      ..close();
    a.path(hull, frame, 3.4);
    a.wash(hull, night ? 0xff61666e : ivory, night ? 0xff35383e : steel);
    final window = Path()
      ..moveTo(9, 64)
      ..lineTo(9, 48)
      ..lineTo(34, 17)
      ..lineTo(102, 17)
      ..lineTo(102, 64)
      ..lineTo(9, 64)
      ..close();
    a.path(window, frame, 3.6);
    a.wash(window, light.zenith, light.horizon);
    c.save();
    c.clipPath(window);
    a.glow(40, 37, 26, 0xbfffffff);
    a.oval(40, 37, 8, 8, ivory);
    if (night) a.oval(43, 34, 7, 7, 0xff454951);
    a.path(
      Path()
        ..moveTo(6, 54)
        ..cubicTo(45, 26, 69, 69, 106, 33)
        ..lineTo(106, 70)
        ..lineTo(6, 70),
      light.secondary & 0x00ffffff | 0x77000000,
    );
    a.path(
      Path()
        ..moveTo(6, 49)
        ..cubicTo(37, 60, 65, 39, 106, 57)
        ..lineTo(106, 70)
        ..lineTo(6, 70),
      light.primary,
    );
    for (final x in [19.0, 24.0, 80.0, 88.0, 94.0]) {
      final h = x == 88 ? 22.0 : 15.0;
      a.box(x, 67 - h, 5, h + 4, 0, frame);
      a.line(x + 2, 70 - h, x + 2, 65, glass, .6);
    }
    for (final x in [21.0, 74.0]) {
      a.line(x, 17, x, 64, frame, 2);
    }
    a.line(61, 11, 31, 68, 0x33ffffff, 6);
    a.line(71, 11, 41, 68, 0x33ffffff, 2);
    c.restore();
    a.path(
      Path()
        ..moveTo(144, 57)
        ..lineTo(152, 57)
        ..lineTo(157, 62)
        ..lineTo(171, 62),
      frame,
      1,
    );
    a.line(155, 57, 166, 57, glass, 1.3);
    a.oval(171, 62, 1.45, 1.45, glass);
    a.box(25, 63, 53, 4, 0, frame);
    a.line(28, 64, 74, 64, glass, .9);
    // Cabinet, reading lamp and wall display.
    a.box(113, 25, 30, 34, 0, frame);
    a.box(115, 27, 26, 30, 0, light.secondary);
    if (objects[3] == null) a.star(128, 42, 5, glass);
    a.line(108, 10, 108, 24, frame, 1);
    a.glow(108, 29, 18, 0xcfffffff);
    a.box(103, 23, 10, 7, 0, frame);
    a.line(104, 29, 112, 29, ivory, 2);
    a.box(144, 51, 26, 3, 0, frame);
    for (int i = 0; i < 4; i++) {
      a.box(
        146 + i * 5.0,
        40 + i % 3 * 2.0,
        4,
        11 - i % 3 * 2.0,
        1,
        [steel, frame, glass, 0xff646d7c][i],
      );
    }
    a.oval(90, 101, 86, 32, frame);
    a.oval(90, 98, 86, 31, night ? 0xff494e55 : 0xff68717a);
    a.wash(
      Path()..addOval(const Rect.fromLTWH(9, 70, 162, 56)),
      night ? 0xff656a73 : ivory,
      night ? 0xff3c4148 : 0xffa3aab4,
    );
    a.oval(90, 98, 85, 31, glass, 1.2);
    a.oval(95, 105, 40, 16, frame);
    a.wash(
      Path()..addOval(const Rect.fromLTWH(57, 89, 76, 30)),
      light.primary,
      frame,
    );
    a.oval(95, 104, 38, 15, glass, .8);
    a.glow(95, 103, 30, light.beam(77));
    a.oval(95, 104, 33, 12, light.beam(140), .7);
    // Bed pod.
    a.oval(34, 100, 26, 6, 0x3525282e);
    a.box(10, 77, 46, 24, 0, frame);
    a.box(11, 75, 44, 20, 0, ivory);
    a.box(15, 77, 14, 14, 0, rim);
    a.box(28, 75, 27, 20, 0, light.primary);
    a.line(32, 78, 32, 92, glass, 1.4);
    a.star(43, 84, 5, ivory);
    a.star(49, 88, 2, ivory);
    // Desk.
    a.oval(137, 100, 23, 5, 0x3525282e);
    a.box(119, 82, 35, 18, 0, frame);
    a.box(122, 85, 29, 10, 0, steel);
    a.line(133, 88, 141, 88, glass, 1.2);
    a.box(116, 80, 41, 6, 0, frame);
    a.line(118, 81, 155, 81, rim, 2);
    a.item(2, const Rect.fromLTWH(155, 63, 20, 27));
    for (final (slot, id) in objects.indexed) {
      if (id == null) continue;
      final rect = RoomLayout.bounds(id);
      if (slot != 3) {
        a.oval(rect.center.dx, rect.bottom, rect.width * .55, 1.5, 0x5525282e);
      }
      if (id == 8) a.glow(rect.center.dx, rect.center.dy, 16, 0xaaffc750);
      a.item(id, rect);
    }
  }

  @override
  bool shouldRepaint(RoomPainter old) =>
      hour != old.hour || !listEquals(objects, old.objects);
}

class FriendPainter extends CustomPainter {
  FriendPainter(this.phase, this.happy, this.sleep, this.progress);
  final double phase, progress;
  final bool happy, sleep;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 180, s.height / 144);
    final p = RoomLayout.pet(progress);
    c.translate(p.dx, p.dy);
    c.scale(RoomLayout.petScale);
    Art(c).cat(
      phase: phase,
      happy: happy,
      sleep: sleep && !happy,
      walking: progress > 0 && progress < 1,
    );
  }

  @override
  bool shouldRepaint(FriendPainter old) =>
      phase != old.phase ||
      happy != old.happy ||
      sleep != old.sleep ||
      progress != old.progress;
}

class Landscape extends CustomPainter {
  Landscape(this.zone);
  final int zone;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 180, s.height / 90);
    c.clipRect(const Rect.fromLTWH(0, 0, 180, 90));
    final a = Art(c);
    final light = [Daylight.morning, Daylight.noon, Daylight.sunset][zone];
    a.wash(
      Path()..addRect(const Rect.fromLTWH(0, 0, 180, 90)),
      light.zenith,
      light.horizon,
    );
    a.glow(121, 28, 35, 0xbbffffff);
    a.oval(121, 28, 13, 13, 0xfff5f6f8);
    a.path(
      Path()
        ..moveTo(0, 44)
        ..quadraticBezierTo(33, 15, 80, 43)
        ..quadraticBezierTo(126, 8, 180, 39)
        ..lineTo(180, 90)
        ..lineTo(0, 90),
      0x6642474e,
    );
    if (zone == 2) {
      for (final (x, h) in [
        (0.0, 34.0),
        (14.0, 54.0),
        (29.0, 29.0),
        (48.0, 47.0),
        (65.0, 33.0),
        (105.0, 26.0),
        (133.0, 44.0),
        (151.0, 55.0),
        (166.0, 30.0),
      ]) {
        a.box(x, 66 - h, 17, h, 0, light.ink);
        a.line(x + 5, 72 - h, x + 5, 62, 0xfff5f6f8, 1.4);
        a.line(x + 9, 72 - h, x + 9, 63, 0xffcbd0d6, .7);
      }
    } else if (zone == 1) {
      a.box(-2, 39, 184, 55, 0, 0xff808892);
      a.item(5, const Rect.fromLTWH(30, 18, 32, 29));
      for (final x in [7.0, 32.0, 78.0, 124.0, 153.0]) {
        a.line(x, 49, x + 14, 49, 0xfff5f6f8, 1);
        a.line(x + 7, 53, x + 25, 53, 0xffdfe2e6, .7);
      }
    } else {
      for (final (x, y) in [
        (3.0, 33.0),
        (23.0, 22.0),
        (48.0, 36.0),
        (148.0, 33.0),
        (172.0, 21.0),
      ]) {
        a.line(x, y, x, 70, light.ink, 3);
        a.oval(x, y, 16, 19, 0xff555c66);
        a.oval(x - 4, y - 4, 12, 14, 0xff8c939d);
      }
    }
    a.path(
      Path()
        ..moveTo(0, 53)
        ..quadraticBezierTo(92, 69, 180, 52)
        ..lineTo(180, 90)
        ..lineTo(0, 90),
      [0xffb9c0c9, 0xffd9dde3, 0xff5c626b][zone],
    );
    a.oval(90, 77, 35, 7, 0x7725282e);
    a.oval(90, 77, 35, 7, 0xfff5f6f8, 1);
    for (final x in [12.0, 36.0, 134.0, 157.0]) {
      a.item([0, 4, 8][zone], Rect.fromLTWH(x, 57, 16, 19));
    }
    c.translate(87, 76);
    c.scale(2.4);
    a.cat();
  }

  @override
  bool shouldRepaint(Landscape old) => zone != old.zone;
}
