import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as im;

import 'drawing_model.dart';

const side = 224;
typedef Sprite = ({
  Uint8List png,
  String color,
  String shape,
  String? accent,
  Motif? motif,
});

im.Image decodePhoto(Uint8List bytes) {
  final source = im.bakeOrientation(im.decodeImage(bytes)!);
  // Copy only pixels into a fresh image without EXIF.
  final scaled = im.copyResize(
    source,
    width: source.width >= source.height ? 960 : null,
    height: source.height > source.width ? 960 : null,
  );
  return im.Image.fromBytes(
    width: scaled.width,
    height: scaled.height,
    bytes: scaled.getBytes(order: im.ChannelOrder.rgb).buffer,
    numChannels: 3,
  );
}

class Cutout {
  Cutout(this.photo, this.mask);
  final im.Image photo;
  final Uint8List mask;
  Uint8List get rgb => photo.getBytes(order: im.ChannelOrder.rgb);
  Uint8List preview() {
    final layer = im.Image(width: side, height: side, numChannels: 4);
    for (final p in photo) {
      layer.setPixelRgba(
        p.x,
        p.y,
        p.r,
        p.g,
        p.b,
        mask[p.y * side + p.x] == 1 ? 255 : 45,
      );
    }
    return im.encodePng(layer, level: 1);
  }

  void brush(int x, int y, bool restore, {int radius = 7}) {
    for (int j = max(0, y - radius); j <= min(side - 1, y + radius); j++) {
      for (int i = max(0, x - radius); i <= min(side - 1, x + radius); i++) {
        if ((x - i) * (x - i) + (y - j) * (y - j) <= radius * radius) {
          mask[j * side + i] = restore ? 1 : 0;
        }
      }
    }
  }
}

// Learn several background colours from the crop perimeter. Keep the most
// central connected foreground, including holes and differently coloured parts.
Cutout segment(im.Image crop) {
  final image = im.copyResize(
    crop,
    width: side,
    height: side,
    interpolation: im.Interpolation.average,
  );
  final mask = Uint8List(side * side);
  final counts = <int, int>{};
  int bin(im.Pixel p) =>
      (p.r.toInt() >> 4) * 256 + (p.g.toInt() >> 4) * 16 + (p.b.toInt() >> 4);
  for (final p in image) {
    if (p.x < 6 || p.y < 6 || p.x >= side - 6 || p.y >= side - 6) {
      counts.update(bin(p), (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final sorted = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  final bg = sorted.take(32).where((b) => counts[b]! >= 18).toList();
  if (bg.isEmpty) bg.addAll(sorted.take(8));
  for (final p in image) {
    if (p.x == 0 || p.x == side - 1 || p.y == 0 || p.y == side - 1) continue;
    final background = bg.any((c) {
      final dr = p.r - ((c >> 8) * 16 + 8),
          dg = p.g - (((c >> 4) & 15) * 16 + 8),
          db = p.b - ((c & 15) * 16 + 8);
      return dr * dr + dg * dg + db * db < 36 * 36;
    });
    if (!background) mask[p.y * side + p.x] = 1;
  }
  var best = <int>[];
  double bestScore = 0;
  for (var i = 0; i < mask.length; i++) {
    if (mask[i] == 0) continue;
    final queue = [i];
    mask[i] = 0;
    double score = 0;
    for (var at = 0; at < queue.length; at++) {
      final k = queue[at],
          dx = k % side - side ~/ 2,
          dy = k ~/ side - side ~/ 2;
      score += 1 / (1 + (dx * dx + dy * dy) / 2400);
      for (final j in [k - 1, k + 1, k - side, k + side]) {
        if (mask[j] != 0) {
          mask[j] = 0;
          queue.add(j);
        }
      }
    }
    if (score > bestScore) {
      bestScore = score;
      best = queue;
    }
  }
  for (final i in best) {
    mask[i] = 1;
  }
  return Cutout(image, mask);
}

String colorName(int rgb) {
  final r = rgb >> 16, g = (rgb >> 8) & 255, b = rgb & 255;
  final high = max(r, max(g, b)), low = min(r, min(g, b));
  if (high < 48) return 'hitam';
  if (high - low < 26) return high > 205 ? 'putih' : 'abu-abu';
  if (b == high) return r > g + 25 ? 'ungu' : 'biru';
  if (g == high) return b > r + 30 && g - b < 38 ? 'toska' : 'hijau';
  if (b > g + 25) return 'merah muda';
  if (g > r * .78) return 'kuning';
  if (g > r * .45) return r < 175 ? 'cokelat' : 'jingga';
  return 'merah';
}

// Only high-level evidence crosses from the photograph into the illustrator.
class Appearance {
  Appearance(
    this.primary,
    this.secondary,
    this.aspect,
    this.coverage,
    this.roundness,
    this.handleLeft, {
    this.regions,
    this.cable = false,
  });
  final int primary;
  final int? secondary;
  final double aspect, coverage, roundness;
  final bool handleLeft;
  final Float32List? regions;
  final bool cable;
  String get shape => aspect > 1.25
      ? 'melebar'
      : aspect < .8
      ? 'menjulang'
      : 'seimbang';
}

Appearance? observe(Cutout cut) {
  int l = side, t = side, r = 0, b = 0, n = 0;
  for (int k = 0; k < cut.mask.length; k++) {
    if (cut.mask[k] == 0) continue;
    l = min(l, k % side);
    r = max(r, k % side);
    t = min(t, k ~/ side);
    b = max(b, k ~/ side);
    n++;
  }
  if (n < 30 || r <= l || b <= t) return null;
  final w = r - l + 1, h = b - t + 1;
  final samples = <String, List<int>>{};
  int left = 0, right = 0;
  final rows = List.filled(h, 0), counts = List.filled(w, 0);
  final columns = List.filled(w, (side, 0));
  for (int y = t; y <= b; y++) {
    for (int x = l; x <= r; x++) {
      if (cut.mask[y * side + x] == 0) continue;
      final pixel = cut.photo.getPixel(x, y);
      final red = pixel.r.toInt(),
          green = pixel.g.toInt(),
          blue = pixel.b.toInt();
      final name = colorName((red << 16) + (green << 8) + blue);
      final c = samples.putIfAbsent(name, () => [0, 0, 0, 0]);
      c[0]++;
      c[1] += red;
      c[2] += green;
      c[3] += blue;
      final u = (x - l) / w;
      if (u < .25) left++;
      if (u > .75) right++;
      rows[y - t]++;
      counts[x - l]++;
      final col = columns[x - l];
      columns[x - l] = (min(col.$1, y), max(col.$2, y));
    }
  }
  final colors = samples.values.toList()..sort((a, b) => b[0].compareTo(a[0]));
  int average(List<int> c) =>
      ((c[1] ~/ c[0]) << 16) + ((c[2] ~/ c[0]) << 8) + (c[3] ~/ c[0]);
  double thickness(double f) {
    final col = columns[(f * (w - 1)).round()];
    return max(0, col.$2 - col.$1 + 1) / h;
  }

  final shoulder = (thickness(.065) + thickness(.935)) / 2;
  final center = (thickness(.25) + thickness(.75)) / 2;
  final roundness = ((center - shoulder) * 2.4).clamp(0.0, 1.0);
  bool narrowEnd(List<int> widths) {
    final limit = widths.reduce(max) * .18;
    final length = max(3, (widths.length * .14).ceil());
    if (length * 2 >= widths.length) return false;
    return widths.take(length).every((v) => v <= limit) ||
        widths.reversed.take(length).every((v) => v <= limit);
  }

  final primary = average(colors.first);
  final secondary = colors.length > 1 && colors[1][0] > n * .04
      ? average(colors[1])
      : null;
  // Normalize the mask, preserving holes and the location of contrasting
  // parts. The last two channels locate the centre of mass inside each cell.
  const d = PatchNet.width;
  final regions = Float32List(d * d * PatchNet.channels);
  final scale = max(w, h) / (d - 2);
  final cx = (l + r + 1) / 2, cy = (t + b + 1) / 2;
  final lum =
      ((primary >> 16) + 2 * ((primary >> 8) & 255) + (primary & 255)) / 4;
  final trim = secondary == null ? null : colorName(secondary);
  for (int j = 1; j < d - 1; j++) {
    for (int i = 1; i < d - 1; i++) {
      final index = (j * d + i) * PatchNet.channels;
      for (int dy = 0; dy < 6; dy++) {
        final y = (cy + (j - d / 2 + (dy + .5) / 6) * scale).floor();
        if (y < t || y > b) continue;
        for (int dx = 0; dx < 6; dx++) {
          final x = (cx + (i - d / 2 + (dx + .5) / 6) * scale).floor();
          if (x < l || x > r || cut.mask[y * side + x] == 0) continue;
          regions[index] += 1 / 36;
          regions[index + 3] += (dx - 2.5) / 54;
          regions[index + 4] += (dy - 2.5) / 54;
          final p = cut.photo.getPixel(x, y);
          if ((p.r + 2 * p.g + p.b) / 4 < lum - 65) {
            regions[index + 2] += 1 / 36;
          } else if (trim != null &&
              colorName(p.r.toInt() << 16 | p.g.toInt() << 8 | p.b.toInt()) ==
                  trim) {
            regions[index + 1] += 1 / 36;
          }
        }
      }
    }
  }
  return Appearance(
    primary,
    secondary,
    w / h,
    n / (w * h),
    roundness,
    left < right * .68,
    regions: regions,
    cable: narrowEnd(rows) || narrowEnd(counts),
  );
}

const _subjects = <Motif, String>{
  Motif.mouse: 'tetikus|mouse|computer mouse|gaming mouse|wireless mouse|optical mouse|magic mouse|maus',
  Motif.keyboard: 'papan ketik|keyboard',
  Motif.laptop: 'laptop|notebook|macbook',
  Motif.gamepad: 'gamepad|joystick|stik game|stik ps|tuas permainan|controller',
  Motif.remote: 'remot|remote',
  Motif.glasses:
      'kacamata|kaca mata|glasses|sunglasses|eyeglasses|kacamata hitam',
  Motif.cup: 'cangkir|mug|cup|kopi|cawan|gelas bergagang',
  Motif.bottle: 'botol|termos|tumbler|bottle',
  Motif.jar: 'toples|gelas|stoples|kaleng|tabung',
  Motif.vase: 'vas|kendi|parfum',
  Motif.bowl: 'mangkuk|mangkok|piring',
  Motif.camera: 'kamera|camera',
  Motif.phone: 'ponsel|hp|smartphone|telepon|handphone|tablet',
  Motif.book: 'buku|komik|novel|diari|jurnal|kamus',
  Motif.watch: 'jam tangan|arloji',
  Motif.clock: 'jam|arloji meja|stopwatch',
  Motif.satchel: 'tas|ransel|dompet',
  Motif.headphones: 'headphone|headset|headphones',
  Motif.flower: 'bunga|anggrek|mawar|tulip',
  Motif.apple: 'apel|jeruk|lemon|tomat|buah',
  Motif.leaf: 'daun|pakis',
  Motif.mushroom: 'jamur',
  Motif.shell: 'kerang|cangkang',
  Motif.star: 'bintang|bintang laut',
  Motif.candle: 'lilin',
  Motif.lamp: 'lampu',
  Motif.ball: 'bola|kelereng',
  Motif.pen: 'pena|pensil|pulpen|spidol|krayon',
  Motif.envelope: 'amplop|surat',
  Motif.key: 'kunci',
  Motif.radio: 'radio|speaker|pengeras suara',
  Motif.boat: 'perahu|kapal',
  Motif.umbrella: 'payung',
  Motif.gem: 'permata|berlian|kristal',
  Motif.heart: 'hati|love',
  Motif.cat: 'kucing|boneka kucing',
  Motif.planter: 'pot|tanaman',
  Motif.monitor: 'monitor|televisi|komputer|tv|layar',
  Motif.box: 'kotak|kado|hadiah|peti|kardus',
  Motif.kettle: 'teko|ketel',
  Motif.fish: 'ikan',
  Motif.butterfly: 'kupu-kupu|kupu kupu',
  Motif.ribbon: 'pita',
  Motif.ring: 'cincin',
  Motif.guitar: 'gitar',
  Motif.iceCream: 'es krim|eskrim',
  Motif.banana: 'pisang',
  Motif.shoe: 'sepatu',
  Motif.chair: 'kursi',
  Motif.hat: 'topi',
  Motif.cutlery: 'sendok|sendok kayu',
  Motif.ghost: 'hantu|boneka hantu',
};

Motif? motifFor(String subject) {
  final name = subject.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  for (final entry in _subjects.entries) {
    for (final word in entry.value.split('|')) {
      if (name == word || name.startsWith('$word ')) return entry.key;
    }
  }
  return null;
}

int _mix(int a, int b, double f) {
  int at(int shift) =>
      (((a >> shift) & 255) * (1 - f) + ((b >> shift) & 255) * f).round();
  return at(16) << 16 | at(8) << 8 | at(0);
}

Sprite illustrate(
  DrawingModel model,
  Appearance ref,
  String subject, {
  double? form,
  double? weight,
  bool followShape = false,
  bool shaded = true,
}) {
  final motif = followShape ? null : motifFor(subject);
  final specs = motif == Motif.glasses, mouse = motif == Motif.mouse;
  final name = subject.toLowerCase();
  final wired = RegExp('wireless|nirkabel|tanpa kabel|bluetooth').hasMatch(name)
      ? false
      : ref.cable || name.contains('kabel') || name.contains('wired');
  final u = specs
      ? ((ref.aspect - 1.9) * .4 + .32 * (1 - ref.roundness)).clamp(.0, 1.0)
      : mouse
      ? ((min(ref.aspect, 1 / ref.aspect) - .42) * 1.95).clamp(.0, 1.0)
      : ((ref.aspect - .55) * .86).clamp(.0, 1.0);
  final v = specs
      ? ((ref.coverage - .13) * 1.85).clamp(.0, 1.0)
      : mouse
      ? (wired ? 1.0 : 0.0)
      : ref.secondary == null
      ? 0.15
      : 0.66;
  final shape = motif == null
      ? model.patches.draw(ref.regions!, shaded: shaded)
      : model.draw(motif, form ?? u, weight ?? v);
  if (!shape.any((v) => v != 0)) {
    throw const FormatException('Potongan terlalu tipis untuk digambar.');
  }
  final dark = name.contains('hitam');
  final base = ref.primary;
  final graphite =
      (mouse || motif == null) &&
      max(base >> 16, max((base >> 8) & 255, base & 255)) < 88;
  final outline = mouse || graphite ? 0x241e38 : 0x382c42;
  final main = graphite
      ? _mix(base, 0x828cad, .38)
      : _mix(base, 0xffe8ce, .085);
  final trim = ref.secondary ?? (mouse ? 0x62e9d5 : _mix(main, 0xffdeab, .45));
  final palette = <int>[
    0,
    main,
    trim,
    dark ? 0x43506c : _mix(0xa7e3ee, main, .16),
    0xfffdf1,
    outline,
    _mix(main, 0xfff4dc, .42),
    _mix(main, outline, .38),
    0xffefcc,
    mouse ? outline : 0x47977c,
    0xffbb55,
  ];
  final image = im.Image(width: grid, height: grid, numChannels: 4);
  final flip = ref.handleLeft && motif == Motif.cup;
  void paint(int x, int y, int color, [int alpha = 255]) {
    image.setPixelRgba(
      flip ? grid - 1 - x : x,
      y,
      color >> 16,
      (color >> 8) & 255,
      color & 255,
      alpha,
    );
  }

  int bottom = 0;
  for (var k = 0; k < cells; k++) {
    if (shape[k] != 0) bottom = k ~/ grid;
  }
  // Place on a common baseline for the room, leaving two pixels for a shadow.
  final rise = 28 - bottom;
  for (int i = 0; i < cells; i++) {
    if (shape[i] == 0) continue;
    final x = i % grid, y = i ~/ grid + rise;
    paint(x, y + 2, outline, 65);
  }
  for (int i = 0; i < cells; i++) {
    if (shape[i] == 0) continue;
    final x = i % grid, y = i ~/ grid + rise;
    if (mouse && shape[i] == PaintId.stem.index) {
      paint(x, y, outline);
      continue;
    }
    for (final delta in [-1, 1, -grid, grid]) {
      final j = i + delta;
      if (shape[j] == 0) paint(j % grid, j ~/ grid + rise, outline);
    }
    final m = shape[i];
    var c = palette[m];
    if (m == PaintId.body.index ||
        m == PaintId.accent.index ||
        m == PaintId.glass.index) {
      if (shape[i + grid] == 0 || shape[i + 1] == 0) {
        c = _mix(c, outline, .32);
      } else if (shape[i - grid] == 0 || shape[i - 1] == 0) {
        c = _mix(c, 0xfff4dc, .34);
      }
    }
    paint(x, y, c);
  }
  return (
    png: im.encodePng(image),
    color: colorName(base),
    shape: ref.shape,
    accent: ref.secondary == null ? null : colorName(ref.secondary!),
    motif: motif,
  );
}
