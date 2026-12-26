import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'room_layout.dart';
export 'room_layout.dart';

const ink = 0xff463441,
    bark = 0xff845245,
    wood = 0xffbd774b,
    light = 0xffffd68d,
    snow = 0xfffff3d2,
    leaf = 0xff477761,
    bud = 0xff93b751,
    gold = 0xffffbc40,
    coral = 0xffe87652,
    teal = 0xff328783;

class Brush {
  Brush(this.c);
  final Canvas c;
  final paint = Paint();
  void r(num x, num y, num w, num h, int color) {
    c.drawRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      paint
        ..color = Color(color)
        ..isAntiAlias = false,
    );
  }

  void stamp(List<String> lines, num x, num y, [int size = 1]) {
    const colors = {
      'w': snow,
      'y': gold,
      'g': bud,
      'f': leaf,
      'm': ink,
      'o': wood,
      'r': coral,
      'p': 0xfff0a29a,
      'b': 0xff87c9d1,
      't': light,
      's': bark,
    };
    for (final (i, row) in lines.indexed) {
      for (var j = 0; j < row.length; j++) {
        final color = colors[row[j]];
        if (color != null) {
          r(x + j * size, y + i * size, size, size, color);
        }
      }
    }
  }

  void item(int id, num x, num y, [int size = 2]) {
    final sprite = sprites[id];
    stamp(
      sprite,
      x - (sprite.first.length * size ~/ 2),
      y - sprite.length * size,
      size,
    );
  }

  void cat(
    int x,
    int y,
    int frame, {
    bool sleep = false,
    bool walk = false,
    bool happy = false,
  }) {
    final dy = sleep
        ? 2
        : frame % 6 == 2
        ? 1
        : 0;
    r(x - 11, y - 1, 23, 3, 0x45372c31);
    c.save();
    c.translate(x.toDouble(), y.toDouble() + dy);
    final tail = frame % 4 < 2 ? 0 : -2;
    r(6, -7, 7, 5, ink);
    r(10, -11 + tail, 5, 8 - tail, ink);
    r(11, -10 + tail, 3, 6 - tail, light);
    r(7, -6, 6, 3, wood);
    r(11, -10 + tail, 3, 3, snow);
    stamp(
      [
        '    mmmmmmmmm    ',
        '   myytttttyym   ',
        '   myywwwwwyym   ',
        '   mtwwwwwwwtm   ',
        '   mtwwwwwwwtm   ',
        '   mwwwmmmwwwm   ',
        '    mmm   mmm    ',
      ],
      -8,
      -7,
    );
    if (walk) {
      r(frame.isEven ? -4 : 2, -2, 4, 3, ink);
    }
    stamp(
      [
        ' mm           mm ',
        ' mym         mym ',
        ' myymmmmmmmmmyym ',
        ' myptyyoooyytpym ',
        'myptttofofttttpym',
        'myytttttwtttttyym',
        'mtyttttwwwttttytm',
        'mtttttwwwwwtttttm',
        'mttttwwwwwwwttttm',
        'mwppwwwwwwwwwppwm',
        ' mwwwwwwwwwwwwwm ',
        '  mwwwwwwwwwwwm  ',
        '   mmmmmmmmmmm   ',
      ].map((s) => s.replaceAll('f', 'o')).toList(),
      -8,
      -17,
    );
    for (final dx in [-4, 4]) {
      if (sleep || happy || frame % 19 == 3) {
        r(dx - 1, -9, 3, 1, ink);
        if (happy) {
          r(dx, -10, 1, 1, ink);
        }
      } else {
        r(dx, -11, 2, 3, ink);
        r(dx, -11, 1, 1, snow);
      }
    }
    r(0, -9, 1, 1, bark);
    r(-1, -8, 1, 1, bark);
    r(1, -8, 1, 1, bark);
    r(-3, -5, 7, 1, teal);
    r(0, -5, 2, 2, gold);
    if (happy) {
      stamp(
        [' rr rr ', 'rrrrrrr', 'rrrrrrr', ' rrrrr ', '  rrr  ', '   r   '],
        -3,
        -26 - frame % 2,
      );
    }
    if (sleep) {
      stamp(['wwww', '  w ', ' w  ', 'wwww'], 9, -22 - frame % 3);
    }
    c.restore();
  }

  void plant(int x, int y) {
    stamp(
      [
        ' g  g  ',
        ' fgfg g',
        'g fg fg',
        ' gfffg ',
        '  fff  ',
        ' ttttt ',
        ' ooooo ',
        '  rrr  ',
        '  sss  ',
      ],
      x - 7,
      y - 18,
      2,
    );
  }

  void star(int x, int y, int col) {
    r(x, y - 2, 1, 5, col);
    r(x - 2, y, 5, 1, col);
  }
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
    // Collection cells can be wide. Centre the sprite on its own footprint.
    final unit = size.shortestSide / 24;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(unit);
    Brush(canvas).item(id, 0, sprites[id].length);
  }

  @override
  bool shouldRepaint(_ToyPainter old) => old.id != id;
}

class RoomPainter extends CustomPainter {
  RoomPainter(this.hour, this.objects);
  final int hour;
  final List<int?> objects;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(
      size.width / RoomLayout.size.width,
      size.height / RoomLayout.size.height,
    );
    final b = Brush(canvas), r = b.r;
    final night = hour >= 19 || hour < 5, dusk = hour >= 16 && hour < 19;
    final edge = night ? 0xff493957 : 0xff925946;
    final panel = night ? 0xff675978 : 0xfff3be80;
    final deep = night ? 0xff504567 : 0xffd99c67;
    // Two sloping walls and a planked floor.
    for (int x = 0; x < 180; x++) {
      final d = (x - 90).abs();
      final y = 3 + d ~/ 3;
      final floor = y + 66;
      r(x, y, 1, 134 - d * 2 ~/ 3, edge);
      r(x, y + 2, 1, 62, x < 90 ? panel : deep);
      r(x, y + 3, 1, 2, wood);
      r(x, y + 60, 1, 4, bark);
      r(x, y + 60, 1, 1, light);
      if (x % 9 == 0) {
        r(x, y + 6, 1, 54, 0x1977414b);
      }
      for (int j = 0; j < 60 - 2 * d ~/ 3; j++) {
        final z = floor + j;
        final seam = (z + x ~/ 3) % 7;
        final tone = ((x - z * 3 + 600) ~/ 37 + (z + x ~/ 3) ~/ 7) % 3;
        r(
          x,
          z,
          1,
          1,
          seam == 0 || ((x - z * 3 + 600) % 53 < 2)
              ? 0xffb57354
              : [0xffedb479, 0xffe8a56c, 0xffeeb17e][tone],
        );
      }
    }
    for (final x in [0, 88, 176]) {
      final y = 3 + (x - 90).abs() ~/ 3;
      r(x, y, 4, 66, bark);
      r(x + 1, y, 1, 63, wood);
    }
    // Window with hills, sky and sill.
    r(28, 26, 46, 40, bark);
    r(30, 28, 42, 35, snow);
    r(
      32,
      30,
      38,
      31,
      night
          ? 0xff404474
          : dusk
          ? 0xfff99574
          : 0xff91cdd3,
    );
    r(55, 33, 7, 7, night ? snow : 0xffffdf81);
    if (night) {
      r(58, 32, 5, 6, 0xff404474);
      b.star(38, 34, snow);
      b.star(65, 41, snow);
    } else {
      r(35, 38, 11, 2, snow);
      r(38, 36, 5, 2, snow);
      r(58, 44, 10, 2, snow);
    }
    for (int x = 32; x < 70; x++) {
      final y = 49 + ((x - 38).abs() % 22 - 11).abs() ~/ 2;
      r(x, y, 1, 62 - y, night ? 0xff384468 : 0xff64948a);
      r(x, 57 - (x % 5), 1, 5 + x % 5, night ? 0xff303652 : bud);
    }
    r(49, 28, 2, 34, snow);
    r(31, 45, 40, 2, snow);
    const sill = RoomLayout.sill;
    r(sill.left, sill.top, sill.width, sill.height, bark);
    r(26, 63, 51, 2, light);
    for (int i = 0; i < 30; i++) {
      final k = (i - 15).abs() ~/ 3;
      r(26, 29 + i, 3 + k, 1, leaf);
      r(72 - k, 29 + i, 3 + k, 1, leaf);
    }
    r(26, 43, 6, 2, gold);
    r(70, 43, 5, 2, gold);
    // Hanging vine and pendant lamp.
    for (int i = 0; i < 31; i++) {
      r(12 + i, 32 - i ~/ 3, 1, 3, leaf);
      if (i % 5 == 0) {
        r(11 + i, 33 - i ~/ 3, 3, 5 + i % 4, bud);
        r(13 + i, 37 - i ~/ 3, 2, 4, leaf);
      }
    }
    r(108, 13, 1, 11, bark);
    r(105, 22, 7, 2, bark);
    r(103, 24, 11, 3, wood);
    r(102, 27, 13, 2, light);
    r(106, 29, 5, 3, snow);
    r(141, 51, 30, 4, bark);
    r(141, 50, 30, 2, light);
    for (int i = 0; i < 6; i++) {
      r(
        144 + i * 4,
        40 + i % 3,
        3,
        10 - i % 3,
        [coral, leaf, ink, teal, gold, bark][i],
      );
      r(144 + i * 4, 43 + i % 3, 3, 1, snow);
    }
    if (objects[3] == null) {
      r(127, 34, 2, 2, bark);
      b.star(128, 40, light);
    } else {
      // Small picture hook shared by all three wall decorations.
      final frame = RoomLayout.bounds(objects[3]!);
      final top = frame.top;
      r(127, top - 4, 2, 4, bark);
      r(127, top - 4, 2, 1, light);
      if (objects[3] != 3) {
        r(119, top - 2, 18, frame.height + 4, 0xffac7058);
        r(120, top - 1, 16, frame.height + 2, 0xff844e57);
      }
    }
    // Tea table.
    r(118, 84, 37, 10, bark);
    r(119, 93, 4, 7, bark);
    r(150, 93, 4, 7, bark);
    const desk = RoomLayout.desk;
    r(desk.left, desk.top + 1, desk.width, desk.height - 1, wood);
    r(desk.left, desk.top, desk.width, 3, light);
    r(133, 89, 6, 1, gold);
    b.plant(165, 99);
    // Bed, quilt and pillow.
    r(12, 74, 36, 18, bark);
    r(10, 84, 45, 16, wood);
    r(10, 82, 45, 12, snow);
    r(12, 80, 14, 9, light);
    r(13, 79, 12, 8, snow);
    r(28, 82, 26, 14, teal);
    r(29, 82, 3, 14, 0xff97cbaf);
    for (int i = 0; i < 3; i++) {
      b.star(36 + i * 7, 86 + i % 2 * 5, light);
    }
    r(10, 97, 46, 4, bark);
    r(10, 95, 46, 2, light);
    r(11, 101, 4, 4, bark);
    r(50, 101, 4, 4, bark);
    b.plant(20, 82);
    for (int j = -16; j <= 16; j++) {
      final rad = (28 * math.sqrt(1 - j * j / 274)).floor();
      r(104 - rad, 108 + j, rad * 2, 2, 0xffa9624b);
      if (rad > 8) {
        r(106 - rad, 107 + j, rad * 2 - 4, 1, 0xffca6951);
      }
      if (rad > 13) {
        r(109 - rad, 107 + j, rad * 2 - 10, 1, 0xffffbc72);
      }
      if (rad > 17) {
        r(111 - rad, 107 + j, rad * 2 - 14, 1, 0xffe5835e);
      }
    }
    for (final (slot, id) in objects.indexed) {
      if (id == null) {
        continue;
      }
      final rect = RoomLayout.bounds(id);
      if (slot != 3) {
        final width = rect.width - 2;
        r(rect.center.dx - width / 2, rect.bottom, width, 1, 0x645c3640);
        if (slot == 2) {
          r(rect.left + 3, rect.bottom + 1, rect.width - 6, 1, 0x455c3640);
        }
      }
      if (id == 8) {
        b.star(48, 55, light);
        b.star(71, 51, snow);
      }
      b.stamp(sprites[id], rect.left, rect.top, RoomLayout.scale);
    }
    if (night) {
      // Keep the evening tint inside the isometric walls and floor.
      for (int x = 0; x < 180; x++) {
        final d = (x - 90).abs();
        r(x, 3 + d ~/ 3, 1, 134 - d * 2 ~/ 3, 0x310e1941);
      }
      for (int i = 0; i < 36; i++) {
        final half = 6 + i ~/ 4;
        r(108 - half, 29 + i, 2 * half, 1, ((54 - i) << 24) | 0xffdc87);
      }
      if (objects.first == 8) {
        b.star(60, 55, snow);
      }
    }
  }

  @override
  bool shouldRepaint(RoomPainter old) =>
      old.hour != hour || old.objects.join(',') != objects.join(',');
}

class FriendPainter extends CustomPainter {
  FriendPainter(this.frame, this.happy, this.sleep, this.progress);
  final int frame;
  final bool happy, sleep;
  final double progress;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / RoomLayout.size.width, s.height / RoomLayout.size.height);
    final p = RoomLayout.pet(progress);
    c.translate(p.dx, p.dy);
    c.scale(RoomLayout.petScale);
    Brush(c).cat(
      0,
      0,
      frame,
      happy: happy,
      sleep: sleep && !happy,
      walk: progress > 0 && progress < 1,
    );
  }

  @override
  bool shouldRepaint(FriendPainter old) =>
      frame != old.frame ||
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
    final b = Brush(c), r = b.r;
    final town = zone == 2, sea = zone == 1;
    r(0, 0, 180, 90, town ? 0xff4b507b : 0xff96d3da);
    r(0, 16, 180, 24, town ? 0xff97658a : 0xffbde4d7);
    r(0, 34, 180, 20, town ? 0xffef9273 : 0xffffdfa3);
    r(129, 10, 17, 17, snow);
    r(132, 8, 11, 21, snow);
    if (town) {
      r(134, 7, 13, 16, 0xff4b507b);
    }
    for (int i = 0; i < 8; i++) {
      int x = 13 + i * 21, y = 4 + i * 7 % 25;
      if (town) {
        b.star(x, y, snow);
      } else {
        r(x, y, 14, 2, 0xccfff3d2);
        r(x + 4, y - 2, 6, 2, 0xccfff3d2);
      }
    }
    for (int i = 0; i < 180; i++) {
      final y = 25 + (math.sin(i / 17) * 8).round() + i % 2;
      r(i, y + 10, 1, 28, town ? 0xff705276 : 0xff78a496);
      r(
        i,
        53 - y ~/ 4,
        1,
        48,
        town
            ? 0xff403b61
            : sea
            ? 0xff439ea4
            : leaf,
      );
    }
    if (town) {
      for (int i = 0; i < 11; i++) {
        final x = i * 17, y = 15 + i * 17 % 27;
        r(x, y, 15, 52, ink);
        r(x + 4, y - 4, 7, 4, ink);
        for (int j = 0; j < 6; j++) {
          r(
            x + 3 + (j % 2) * 6,
            y + 4 + j ~/ 2 * 7,
            3,
            4,
            (j + i) % 3 == 0 ? gold : wood,
          );
        }
      }
    }
    for (int i = 0; i < 180; i++) {
      final y = 58 + (math.cos(i / 21) * 6).round();
      r(
        i,
        y,
        1,
        90 - y,
        town
            ? 0xffa15c5e
            : sea
            ? light
            : bud,
      );
      final path = 4 + (90 - i).abs() ~/ 10;
      r(
        i,
        64 + (math.sin(i / 24) * 7).round(),
        1,
        path,
        sea
            ? snow
            : town
            ? 0xffec9366
            : 0xffefd085,
      );
    }
    for (int i = 0; i < 40; i++) {
      final x = i * 29 % 180, y = 58 + (i * 13) % 32;
      if (sea) {
        r(x, y - 14, 6, 1, 0xaaffffff);
      } else if (town) {
        r(x, y, 3, 1, gold);
      } else {
        r(x, y, 2, 3, leaf);
        r(x, y, 2, 1, i.isEven ? snow : gold);
      }
    }
    for (final x in [17, 40, 151, 168]) {
      if (sea) {
        b.item(7, x, 85, 1);
      } else if (town) {
        r(x, 40, 2, 32, ink);
        b.item(8, x, 48);
      } else {
        r(x - 2, 40, 5, 29, bark);
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 14; j++) {
            r(x - j, 20 + i * 11 + j, 2 * j + 1, 2, i == 2 ? leaf : 0xff558958);
          }
        }
      }
    }
    c.translate(90, 79);
    c.scale(1.6);
    b.cat(0, 0, 0);
  }

  @override
  bool shouldRepaint(Landscape old) => zone != old.zone;
}
