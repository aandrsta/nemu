import 'dart:math' as math;
import 'dart:ui';

/// Coordinates refer to the unscaled pixel grid, with the origin at the top left.
abstract final class RoomLayout {
  static const size = Size(180, 144);
  static const scale = 2;
  static const petScale = 1.55;
  static const sill = Rect.fromLTWH(25, 63, 53, 4);
  static const desk = Rect.fromLTWH(116, 80, 41, 6);
  static const wall = Rect.fromLTWH(117, 29, 23, 27);
  static const floor = Rect.fromLTWH(58, 94, 21, 21);
  static const feet = [
    Offset(60, 63),
    Offset(136, 81),
    Offset(68, 112),
    Offset(128, 44),
  ];
  static Rect bounds(int id) {
    final sprite = sprites[id];
    final foot = feet[id % feet.length];
    final w = sprite.first.length * scale.toDouble();
    final h = sprite.length * scale.toDouble();
    return Rect.fromLTWH(foot.dx - w / 2, foot.dy - h, w, h);
  }

  static Offset pet(double progress) {
    // Walk up the centre of the rug before turning towards the window.
    final turn = ((progress - .75) * 4).clamp(0.0, 1.0);
    return Offset(
      94 - (3 * progress + 8 * turn).roundToDouble(),
      110 - (20 * (progress / .75).clamp(0.0, 1.0)).roundToDouble(),
    );
  }

  static Rect petBody(double progress) {
    final p = pet(progress);
    return Rect.fromLTRB(
      p.dx - 8 * petScale,
      p.dy - 17 * petScale,
      p.dx + 15 * petScale,
      p.dy + 3 * petScale,
    );
  }

  static Rect project(Rect rect, Size view) {
    final x = view.width / size.width, y = view.height / size.height;
    return Rect.fromLTRB(
      rect.left * x,
      rect.top * y,
      rect.right * x,
      rect.bottom * y,
    );
  }

  static Rect target(Rect rect, Size view) {
    final image = project(rect, view);
    return Rect.fromCenter(
      center: image.center,
      width: math.min(view.width, math.max(50.0, image.width)),
      height: math.min(view.height, math.max(50.0, image.height)),
    );
  }
}

const sprites = [
  [
    '  yyy  ',
    ' yyryy ',
    '  yyy  ',
    ' g f g ',
    '  gfg  ',
    ' wwwww ',
    '  rrr  ',
    '  sss  ',
  ],
  ['  rrr  ', ' rwrrw ', 'rrrrrrr', ' mmmmm ', '  www  ', '  wmw  ', '  www  '],
  [
    ' g   g ',
    'fg g gf',
    '  ggf  ',
    'g f g g',
    ' fgfgf ',
    '  ooo  ',
    '  rrr  ',
    '  mmm  ',
  ],
  [
    'mmmmmmmmm',
    'mbbbbybbm',
    'mbbbbgbbm',
    'mbggfgfbm',
    'mgfffgffm',
    'mmmmmmmmm',
  ],
  ['  www  ', ' wpwpw ', 'pwpppwp', ' pswsp ', '  pwp  ', ' sppps '],
  ['   m   ', '  wm   ', ' wwmw  ', 'wwwmww ', '   m   ', 'ooooooo', ' mmmmm '],
  [
    ' mmmmmmm ',
    'myoooyoom',
    'myoooyoom',
    'mmmmmmmmm',
    'mooyyyoom',
    'mooomooom',
    ' mmmmmmm ',
  ],
  ['   y   ', '   y   ', 'yyyooyy', ' ryyor ', '  oyo  ', ' ooyyo ', ' y   y '],
  ['  mmm  ', '  yyy  ', ' bbbwb ', ' bwyyb ', ' bywbb ', ' bbywb ', '  mmm  '],
  [' o   o ', 'mmyyymm', ' ywwwy ', ' ywmwy ', ' ywwmy ', ' yyyyy ', ' m   m '],
  ['      m', '     m ', ' oooooo', ' myyyym', ' mmmmom', ' mwmwom', ' mmmmmm'],
  ['   yy  ', '  yy   ', ' yy    ', ' yy   w', ' yy    ', ' yyy  y', '  yyyy '],
];
