import 'dart:typed_data';

import 'package:image/image.dart' as im;
import 'package:material_ui/material_ui.dart';

import '../../core/catalog.dart';
import '../../core/illustration.dart';
import 'sprite.dart';

/// A two-colour stencil preserves the edited boundary and holes without
/// saving any photographic texture. The same mask works for both styles.
Uint8List stencil(Cutout cut, Appearance ref) {
  final image = im.Image(width: side, height: side, numChannels: 4);
  final trim = ref.secondary == null ? null : colorName(ref.secondary!);
  for (final p in cut.photo) {
    if (cut.mask[p.y * side + p.x] == 0) continue;
    final rgb = p.r.toInt() << 16 | p.g.toInt() << 8 | p.b.toInt();
    final color = trim != null && colorName(rgb) == trim
        ? ref.secondary!
        : ref.primary;
    image.setPixelRgba(
      p.x,
      p.y,
      color >> 16,
      color >> 8 & 255,
      color & 255,
      255,
    );
  }
  return im.encodePng(image, level: 1);
}

const legacyColors = {
  'merah': 0xdb4551,
  'jingga': 0xf48145,
  'biru': 0x4188ce,
  'merah muda': 0xff7799,
  'hijau': 0x179762,
  'kuning': 0xffbb35,
  'putih': 0xfff4da,
  'hitam': 0x252a31,
  'ungu': 0x905999,
  'abu-abu': 0x818996,
  'cokelat': 0x865342,
};
const _icons = <String, IconData>{
  'bowl': Icons.rice_bowl,
  'camera': Icons.photo_camera_rounded,
  'phone': Icons.phone_android,
  'book': Icons.menu_book_rounded,
  'watch': Icons.watch,
  'clock': Icons.alarm_rounded,
  'satchel': Icons.backpack_rounded,
  'headphones': Icons.headphones_rounded,
  'flower': Icons.local_florist_rounded,
  'apple': Icons.apple,
  'leaf': Icons.eco,
  'star': Icons.star_rounded,
  'lamp': Icons.lightbulb_rounded,
  'ball': Icons.sports_basketball,
  'pen': Icons.edit_rounded,
  'envelope': Icons.markunread_rounded,
  'key': Icons.key_rounded,
  'radio': Icons.radio_rounded,
  'boat': Icons.sailing,
  'umbrella': Icons.umbrella,
  'gem': Icons.diamond,
  'heart': Icons.favorite,
  'cat': Icons.pets,
  'planter': Icons.yard,
  'monitor': Icons.desktop_windows,
  'box': Icons.inventory_2,

  'ring': Icons.donut_large,
  'iceCream': Icons.icecream,
  'chair': Icons.chair,
  'cutlery': Icons.restaurant,
  'keyboard': Icons.keyboard,
  'laptop': Icons.laptop,
  'remote': Icons.settings_remote,
  'gamepad': Icons.sports_esports,
};

bool supportsSymbol(String? motif) =>
    _icons.containsKey(motif) ||
    const ['cup', 'mouse', 'glasses'].contains(motif);

class ScanArt extends StatelessWidget {
  const ScanArt(this.data, this.png, {required this.size, super.key});
  final Data data;
  final Uint8List png;
  final double size;
  @override
  Widget build(BuildContext context) {
    final motif = data['illustration'] as String?;
    final base = Color(
      0xff000000 |
          (data['primary'] as int? ??
              (legacyColors[data['color']] ?? 0x267665)),
    );
    final icon = _icons[motif];
    return Semantics(
      image: true,
      label: data['label'],
      child: SizedBox.square(
        dimension: size,
        child: icon == null
            ? CustomPaint(painter: _ObjectPainter(data, png, base))
            : FittedBox(
                child: Icon(
                  icon,
                  size: 48,
                  color: base,
                  shadows: const [
                    Shadow(
                      color: Color(0x88443550),
                      offset: Offset(0, 1.4),
                      blurRadius: 2,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ObjectPainter extends CustomPainter {
  _ObjectPainter(this.data, this.png, this.base);
  final Data data;
  final Uint8List png;
  final Color base;
  static final _cache = Expando<_Outline>();
  @override
  void paint(Canvas canvas, Size size) {
    final a = Art(canvas);
    final scale = size.shortestSide / 100;
    canvas.translate(
      (size.width - 100 * scale) / 2,
      (size.height - 100 * scale) / 2,
    );
    canvas.scale(scale);
    final body = base.toARGB32();
    const ink = 0xff283040, cream = 0xfffff8de;
    final accent = 0xff000000 | (data['secondary'] as int? ?? 0x79ffdc);
    switch (data['illustration']) {
      case 'mouse':
        final wired = data['cable'] == true;
        if (wired) {
          a.path(
            Path()
              ..moveTo(50, 25)
              ..cubicTo(49, -4, 74, 20, 70, 2),
            ink,
            4,
          );
        }
        final y = wired ? 21.0 : 6.0;
        a.box(20, y, 60, 97 - y, 29, ink);
        a.box(23, y + 3, 54, 89 - y, 26, body);
        a.line(50, y + 2, 50, y + 30, ink, 3);
        a.box(44, y + 12, 12, 19, 6, ink);
        a.box(47, y + 14, 6, 13, 3, accent);
        a.line(34, y + 16, 30, y + 26, 0x77ffffff, 3);
        a.star(50, 72, 7, accent);
      case 'glasses':
        final r = data['square'] == true ? 8.0 : 21.0;
        final w = data['thick'] == true ? 7.0 : 4.0;
        a.line(7, 43, 93, 43, body, w);
        for (final x in [5.0, 56.0]) {
          a.box(x, 31, 39, 38, r, 0xffbcebe5);
          a.line(x + 10, 52, x + 20, 41, cream, 4);
          a.box(x, 31, 39, 38, r, body, w);
        }
      case 'cup':
        if (data['left'] == true) {
          canvas.translate(100, 0);
          canvas.scale(-1, 1);
        }
        a.oval(74, 54, 19, 17, body, 8);
        a.box(9, 27, 65, 63, 17, body);
        a.oval(41.5, 29, 32.5, 10, cream);
        a.oval(41.5, 30, 28, 7, 0xff85534a);
        a.line(18, 42, 18, 70, 0x77ffffff, 4);
        a.star(43, 62, 13, accent);
      default:
        final stencil = _cache[png] ??= _Outline(png, body & 0xffffff);
        stencil.paint(a, body, accent, data['shaded'] != false);
    }
  }

  @override
  bool shouldRepaint(_ObjectPainter old) => old.png != png || old.data != data;
}

/// Trace closed edges including interior cutouts. Legacy PNGs are never
/// stretched onto the canvas. The original bytes stay in the local store.
class _Outline {
  _Outline(Uint8List bytes, int sample) {
    final image = im.decodePng(bytes)!;
    outline = _path(image, null);
    trim = image.width == side ? _path(image, sample) : Path();
  }
  late final Path outline, trim;
  Path _path(im.Image image, int? skip) {
    final stride = image.width + 1;
    final edges = <int, List<int>>{};
    void edge(int a, int b) => (edges[a] ??= []).add(b);
    bool inside(int x, int y) {
      if (x < 0 || y < 0 || x >= image.width || y >= image.height) return false;
      final p = image.getPixel(x, y);
      return p.a >= 128 &&
          (skip == null ||
              (p.r.toInt() << 16 | p.g.toInt() << 8 | p.b.toInt()) != skip);
    }

    for (final p in image) {
      final x = p.x, y = p.y;
      if (!inside(x, y)) continue;
      final k = y * stride + x;
      if (!inside(x, y - 1)) edge(k, k + 1);
      if (!inside(x + 1, y)) edge(k + 1, k + stride + 1);
      if (!inside(x, y + 1)) edge(k + stride + 1, k + stride);
      if (!inside(x - 1, y)) edge(k + stride, k);
    }
    final path = Path()..fillType = PathFillType.evenOdd;
    while (edges.isNotEmpty) {
      final start = edges.keys.first;
      int k = start;
      final points = <Offset>[];
      do {
        points.add(Offset((k % stride).toDouble(), (k ~/ stride).toDouble()));
        final next = edges[k]!;
        final last = next.removeLast();
        if (next.isEmpty) edges.remove(k);
        k = last;
      } while (k != start);
      if (points.length < 6) continue;
      final step = image.width > 64 ? 3 : 2;
      final nodes = <Offset>[
        for (int i = 0; i < points.length; i += step) points[i],
      ];
      final first = (nodes.last + nodes.first) / 2;
      path.moveTo(first.dx, first.dy);
      for (int i = 0; i < nodes.length; i++) {
        final p = nodes[i], mid = (p + nodes[(i + 1) % nodes.length]) / 2;
        path.quadraticBezierTo(p.dx, p.dy, mid.dx, mid.dy);
      }
      path.close();
    }
    return path;
  }

  void paint(Art a, int body, int accent, bool shaded) {
    final box = outline.getBounds();
    if (box.isEmpty) return;
    final scale = 90 / box.longestSide;
    a.c.translate(50, 95);
    a.c.scale(scale);
    a.c.translate(-box.center.dx, -box.bottom);
    a.path(outline, 0xff243e42, 4 / scale);
    if (shaded) {
      a.wash(
        outline,
        Color.lerp(Color(body), Colors.white, .25)!.toARGB32(),
        body,
      );
    } else {
      a.path(outline, body);
    }
    a.path(trim, accent);
  }
}

class ScanStage extends StatelessWidget {
  const ScanStage(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    height: 204,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: RadialGradient(
        radius: .85,
        colors: [
          const Color(0xfffff4d8),
          Theme.of(context).scaffoldBackgroundColor,
          Theme.of(context).colorScheme.primaryContainer,
        ],
      ),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          bottom: 20,
          child: Container(
            width: 180,
            height: 29,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(90),
              color: const Color(0x19003330),
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
        child,
      ],
    ),
  );
}
