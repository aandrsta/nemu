import 'dart:math' as math;
import 'dart:ui';

/// Coordinates refer to the room artboard, with the origin at the top left.
abstract final class RoomLayout {
  static const size = Size(180, 144);

  static const petScale = 1.55;
  static const sill = Rect.fromLTWH(25, 63, 53, 4);
  static const desk = Rect.fromLTWH(116, 80, 41, 6);
  static const wall = Rect.fromLTWH(117, 29, 23, 27);
  static const floor = Rect.fromLTWH(58, 94, 21, 21);
  static const feet = [
    Offset(60, 63),
    Offset(136, 81),
    Offset(68, 114),
    Offset(128, 44),
  ];
  static Rect bounds(int id) {
    final foot = feet[id % feet.length];
    final Size(:width, :height) = decorationSizes[id];
    return Rect.fromLTWH(foot.dx - width / 2, foot.dy - height, width, height);
  }

  static Offset pet(double progress) {
    // Walk up the centre of the rug before turning towards the window.
    final turn = ((progress - .75) * 4).clamp(0.0, 1.0);
    return Offset(
      94 - (3 * progress + 8 * turn),
      110 - (20 * (progress / .75).clamp(0.0, 1.0)),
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

// Width and height of each decoration in room coordinates, in catalog order.
const decorationSizes = [
  Size(17, 19),
  Size(17, 16),
  Size(17, 18),
  Size(20, 14),
  Size(17, 15),
  Size(19, 16),
  Size(18, 16),
  Size(18, 15),
  Size(17, 20),
  Size(16, 16),
  Size(17, 17),
  Size(17, 15),
];
