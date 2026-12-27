import 'dart:math';

import 'package:camera/camera.dart' show availableCameras;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as im;
import 'package:material_ui/material_ui.dart';

import '../../core/catalog.dart';
import '../../core/game.dart';
import '../../core/ui.dart';
import 'capture.dart';
import 'drawing_model.dart';
import 'recognition.dart';
import 'scan_art.dart';
import 'sprite.dart';

Future<void> openScanner(BuildContext context, Game game) async {
  final saved = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => Scanner(game)),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('sudah di tas. buka tas untuk menghias kamar.'),
      ),
    );
  }
}

class Scanner extends StatefulWidget {
  const Scanner(
    this.game, {
    super.key,
    this.devices = availableCameras,
    this.recognizer = const Recognizer(),
  });
  final Game game;
  final CameraList devices;
  final Recognizer recognizer;
  @override
  State<Scanner> createState() => _ScannerState();
}

enum _Stage { camera, crop, confirm, card }

class _ScannerState extends State<Scanner> {
  Game get g => widget.game;
  _Stage stage = _Stage.camera;
  bool waiting = false, restore = false;
  final object = TextEditingController(),
      label = TextEditingController(),
      note = TextEditingController();
  late im.Image photo;
  late Uint8List original, preview, maskPng;
  late Cutout cut;
  late Appearance features;

  double? lensShape, rimWidth, cable;
  bool followShape = false, shaded = true;
  late int time, offset, slot;
  late String id;
  late Future<(String, int)?> anchor;
  double x = .5, y = .5, zoom = .85;
  Guesses guesses = noGuesses;
  String? error;
  @override
  void dispose() {
    object.dispose();
    label.dispose();
    note.dispose();
    super.dispose();
  }

  void shutter() {
    final now = g.clock();
    time = now.millisecondsSinceEpoch;
    offset = now.timeZoneOffset.inMinutes;
    id = 'scan-$time-${Random.secure().nextInt(1 << 31)}';
    anchor = g.anchor(time).catchError((_) => null);
  }

  Future<void> process(Future<void> Function() task) async {
    if (waiting) return;
    setState(() {
      waiting = true;
      error = null;
    });
    try {
      await task();
    } catch (_) {
      error = 'belum berhasil. coba lagi atau foto ulang.';
    } finally {
      if (mounted) setState(() => waiting = false);
    }
  }

  Future<void> captured(Uint8List bytes) => process(() async {
    final decoded = await compute(decodePhoto, bytes);
    if (!mounted) return;
    photo = decoded;
    original = im.encodeJpg(photo, quality: 88);
    stage = _Stage.crop;
  });
  Rect region(double width, double height) {
    final size = min(width, height) * zoom;
    return Rect.fromLTWH(
      (x * width - size / 2).clamp(0.0, width - size),
      (y * height - size / 2).clamp(0.0, height - size),
      size,
      size,
    );
  }

  Future<void> analyze() => process(() async {
    final r = region(photo.width.toDouble(), photo.height.toDouble());
    final crop = im.copyCrop(
      photo,
      x: r.left.round(),
      y: r.top.round(),
      width: r.width.round(),
      height: r.height.round(),
    );
    final result = await compute(segment, crop);
    final names = await widget.recognizer.guesses(result.rgb);
    if (!mounted) return;
    cut = result;
    preview = cut.preview();
    guesses = names;
    object.text = names.first?.toLowerCase() ?? '';
    restore = !cut.mask.contains(1);
    stage = _Stage.confirm;
  });
  Future<void> confirmObject() => process(() async {
    if (object.text.trim().isEmpty) {
      error = 'isi nama benda dulu, ya.';
      return;
    }
    final details = observe(cut);
    if (details == null) {
      error = 'potongan kosong. gunakan kuas pulihkan pada benda.';
      return;
    }
    features = details;
    maskPng = stencil(cut, features);
    lensShape = rimWidth = cable = null;
    followShape = false;
    shaded = true;
    slot = suggest(object.text, features.shape).slot;
    label.text = '${object.text.trim()} $color';
    stage = _Stage.card;
  });

  String get color => colorName(features.primary);
  String? get accent =>
      features.secondary == null ? null : colorName(features.secondary!);
  Motif? get symbol {
    final type = motifFor(object.text);
    return supportsSymbol(type?.name) ? type : null;
  }

  Motif? get motif => followShape ? null : symbol;
  Data get design {
    final name = object.text.toLowerCase();
    final wireless = RegExp('wireless|nirkabel|tanpa kabel|bluetooth')
        .hasMatch(name);
    return {
      'illustration': motif?.name ?? 'silhouette',
      'primary': features.primary,
      'secondary': features.secondary,
      'shaded': shaded,
      if (motif == Motif.cup) 'left': features.handleLeft,
      if (motif == Motif.glasses) ...{
        'square': lensShape == null ? features.roundness < .5 : lensShape == 1,
        'thick': rimWidth == null ? features.coverage > .4 : rimWidth == 1,
      },
      if (motif == Motif.mouse)
        'cable': cable == null
            ? !wireless &&
                  (features.cable ||
                      name.contains('kabel') ||
                      name.contains('wired'))
            : cable == 1,
    };
  }

  void save() => process(() async {
    if (label.text.trim().isEmpty) {
      error = 'beri nama temuanmu dulu.';
      return;
    }
    final pin = await anchor;
    if (!mounted) return;
    final info = suggest(object.text, features.shape);
    final text = note.text.trim();
    final story =
        '${text.isEmpty ? "" : "$text\n\n"}aku suka warna $color pada ${object.text.trim().toLowerCase()} ini. ${accent == null ? "" : "ada sentuhan $accent juga. "}sekarang kita bisa menyimpannya di kamar.';
    final item = Keepsake.scan({
      'id': id,
      'time': time,
      'offset': offset,
      'slot': slot,
      'friend': g.name,
      'object': object.text.trim(),
      'label': label.text.trim(),
      'category': info.category,
      'match': info.match,
      'color': color,
      'accent': accent,
      'shape': features.shape,
      ...design,
      'story': story,
      if (pin != null && g.active?.id == pin.$1) ...{
        'route': pin.$1,
        'pin': g.track.closest(time, pin.$2),
      },
    }, maskPng);
    if (await g.collect(item)) {
      if (mounted) Navigator.pop(context, true);
    } else {
      error = 'belum tersimpan. ketuk bawa pulang lagi.';
    }
  });
  void retake() => setState(() {
    stage = _Stage.camera;
    error = null;
    x = y = .5;
    zoom = .85;
    note.clear();
    label.clear();
    object.clear();
  });
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !waiting,
      child: Scaffold(
        appBar: AppBar(
          title: Text('scan benda', style: title(22)),
          automaticallyImplyLeading: false,
          actions: [
            TextButton(
              onPressed: waiting ? null : () => Navigator.pop(context),
              child: const Text('batal'),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: waiting
                  ? const Center(child: CircularProgressIndicator())
                  : stage == _Stage.camera
                  ? Column(
                      children: [
                        if (error != null) Text(error!),
                        Expanded(
                          child: Lens(
                            shutter,
                            captured,
                            devices: widget.devices,
                          ),
                        ),
                      ],
                    )
                  : listPage([
                      if (stage == _Stage.crop) ...cropWidgets(),
                      if (stage == _Stage.confirm) ...confirmation(),
                      if (stage == _Stage.card) ...card(),
                      if (error != null)
                        Text(error!, style: const TextStyle(color: char)),
                      TextButton(
                        onPressed: retake,
                        child: const Text('foto ulang'),
                      ),
                    ], id: stage.name),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> cropWidgets() => [
    const Text(
      'geser bingkai ke satu benda. sisakan sedikit latar di semua sisinya.',
      style: bold,
    ),
    gap,
    AspectRatio(
      aspectRatio: photo.width / photo.height,
      child: LayoutBuilder(
        builder: (context, box) {
          void move(Offset pos) => setState(() {
            x = pos.dx / box.maxWidth;
            y = pos.dy / box.maxHeight;
          });
          return GestureDetector(
            onTapDown: (e) => move(e.localPosition),
            onPanUpdate: (e) => move(e.localPosition),
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(original, fit: BoxFit.fill),
                  Positioned.fromRect(
                    rect: region(box.maxWidth, box.maxHeight),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: milk, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x88000000),
                            spreadRadius: 800,
                            blurStyle: BlurStyle.outer,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
    Slider(
      value: zoom,
      min: .18,
      max: 1,
      onChanged: (v) => setState(() => zoom = v),
    ),
    ActionBtn('kenali benda', analyze),
  ];

  List<Widget> confirmation() => [
    Text(
      guesses.first == null
          ? '${g.name.toLowerCase()} belum yakin. ini benda apa?'
          : '${g.name.toLowerCase()} · kayaknya ini ${guesses.first!.toLowerCase()}. betul?',
      style: title(20),
    ),
    small,
    const Text(
      'pilih benda dan periksa namanya. bentuk dan warna yang terang jadi acuan untuk gambar baru.',
    ),
    small,
    AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, box) {
          void paint(Offset o) {
            cut.brush(
              (o.dx * side / box.maxWidth).floor(),
              (o.dy * side / box.maxHeight).floor(),
              restore,
            );
            setState(() => preview = cut.preview());
          }

          return GestureDetector(
            onPanDown: (e) => paint(e.localPosition),
            onPanUpdate: (e) => paint(e.localPosition),
            child: ColoredBox(
              color: char,
              child: Image.memory(
                preview,
                fit: BoxFit.fill,
                gaplessPlayback: true,
              ),
            ),
          );
        },
      ),
    ),
    small,
    Segments(
      const ['hapus', 'pulihkan'],
      restore ? 1 : 0,
      (i) => setState(() => restore = i == 1),
    ),
    TextButton(
      onPressed: () => setState(() => stage = _Stage.crop),
      child: const Text('atur ulang bingkai'),
    ),
    if (guesses.choices.length > 1 ||
        guesses.first == null && guesses.choices.isNotEmpty)
      Wrap(
        spacing: 6,
        children: [
          for (final name in guesses.choices)
            ActionChip(
              label: Text(name.toLowerCase()),
              onPressed: () => object.text = name.toLowerCase(),
            ),
        ],
      ),
    small,
    TextField(
      controller: object,
      maxLength: 32,
      decoration: InputDecoration(
        labelText: guesses.first == null ? 'nama benda' : 'koreksi nama',
      ),
    ),
    ActionBtn(
      guesses.first == null ? 'gambar ulang' : 'betul, gambar ulang',
      confirmObject,
    ),
    if (guesses.first == null)
      TextButton(
        onPressed: () {
          object.text = 'benda';
          confirmObject();
        },
        child: const Text('gambar dari bentuk tanpa nama'),
      ),
  ];

  List<Widget> card() {
    final info = suggest(object.text, features.shape);
    return [
      heading(
        'kamu nemu sesuatu!',
        sub:
            '${info.category} · $color${accent == null ? "" : " dan $accent"} · ${features.shape}',
      ),
      ScanStage(ScanArt({...design, 'label': object.text}, maskPng, size: 152)),
      small,
      if (symbol != null) ...[
        Segments(
          const ['gaya nemu', 'ikuti siluet'],
          followShape ? 1 : 0,
          (i) => setState(() {
            followShape = i == 1;
          }),
        ),
        gap,
      ],
      if (motif == Motif.mouse) ...[
        section('jenis tetikus'),
        small,
        Segments(
          const ['dari foto', 'nirkabel', 'berkabel'],
          cable == null
              ? 0
              : cable == 0
              ? 1
              : 2,
          (i) => setState(() {
            cable = const <double?>[null, 0, 1][i];
          }),
        ),
      ] else if (motif == Motif.glasses) ...[
        section('bentuk lensa'),
        small,
        Segments(
          const ['dari foto', 'bulat', 'kotak'],
          lensShape == null
              ? 0
              : lensShape == 0
              ? 1
              : 2,
          (i) => setState(() {
            lensShape = const <double?>[null, 0, 1][i];
          }),
        ),
        small,
        section('bingkai'),
        small,
        Segments(
          const ['dari foto', 'tipis', 'tebal'],
          rimWidth == null
              ? 0
              : rimWidth == 0
              ? 1
              : 2,
          (i) => setState(() {
            rimWidth = const <double?>[null, 0, 1][i];
          }),
        ),
      ] else if (motif == null) ...[
        section('bayangan'),
        Segments(
          const ['lembut', 'tegas'],
          shaded ? 1 : 0,
          (i) => setState(() {
            shaded = i == 1;
          }),
        ),
        small,
        const Text(
          'ilustrasi ini mengikuti siluet dan letak warna pada benda. kamu bisa memperbaiki potongan untuk mengubah hasilnya.',
        ),
      ],
      gap,
      TextField(
        controller: label,
        maxLength: 48,
        decoration: const InputDecoration(labelText: 'nama kenangan'),
      ),
      TextField(
        controller: note,
        maxLength: 180,
        maxLines: 2,
        decoration: const InputDecoration(
          labelText: 'catatan kecil (opsional)',
        ),
      ),
      Text(
        'saran ${g.name.toLowerCase()} · ${slots[info.slot]}${info.match == null ? "" : " seperti ${items[info.match!]}"}',
        style: bold,
      ),
      Wrap(
        spacing: 5,
        children: [
          for (final (i, name) in slots.indexed)
            ChoiceChip(
              showCheckmark: false,
              label: Text(name),
              selected: i == slot,
              onSelected: (_) => setState(() => slot = i),
            ),
        ],
      ),
      gap,
      ActionBtn('bawa pulang', save),
      TextButton(
        onPressed: () => setState(() => stage = _Stage.confirm),
        child: const Text('koreksi nama atau bentuk'),
      ),
    ];
  }
}
