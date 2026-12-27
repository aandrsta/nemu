import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:material_ui/material_ui.dart';
import 'package:nemu/app.dart';
import 'package:nemu/core/game.dart';
import 'package:nemu/core/pixels.dart';
import 'package:nemu/features/home/home.dart';
import 'package:nemu/features/scan/capture.dart';
import 'package:nemu/features/scan/recognition.dart';
import 'package:nemu/features/scan/scan.dart';
import 'package:nemu/features/scan/sprite.dart';
import 'package:nemu/features/scan/drawing_model.dart';
import 'package:nemu/features/scan/splash.dart';

import 'fixture.dart';
import '../tool/preview_unseen.dart' show sampleCrop, subjects;
import 'track_test.dart' show cup, souvenir, Gps, turn, drawing;
import 'widget_test.dart' show tap;

class TestRecognizer extends Recognizer {
  const TestRecognizer(this.indices);
  final List<int> indices;
  @override
  Future<Guesses> guesses(Uint8List rgb) async => candidates(indices);
}

im.Image mouseCrop({bool wired = false, bool red = false}) {
  final frame = im.Image(width: side, height: side);
  for (final p in frame) {
    final u = (p.x - 112) / 49, v = (p.y - 128) / 72;
    if (u * u + v * v <= 1 || (wired && u.abs() < .06 && p.y > 7 && p.y < 80)) {
      p.setRgb(red ? 227 : 25, 30, 35);
    } else {
      p.setRgb(198, 208, 220);
    }
  }
  return frame;
}

void mouseTests() {
  test('mouse predictions, manual aliases, cable, wheel, and colour', () {
    final guesses = candidates([674, 673, 673]);
    expect(guesses.first, isNull);
    expect(guesses.choices, ['Tetikus']);
    final wireless = observe(segment(mouseCrop()))!;
    final wired = observe(segment(mouseCrop(wired: true)))!;
    final red = observe(segment(mouseCrop(red: true)))!;
    expect(wireless.cable, isFalse);
    expect(wired.cable, isTrue);
    final art = illustrate(drawing, wired, localName(673)!);
    expect(art.motif, Motif.mouse);
    expect(art.color, 'hitam');
    expect(suggest('Tetikus', 'menjulang').slot, 1);
    expect(illustrate(drawing, red, 'Mouse gaming').color, 'merah');
    expect(
      illustrate(drawing, wired, 'wireless mouse').png,
      orderedEquals(illustrate(drawing, wired, 'Tetikus', weight: 0).png),
    );
    expect(
      illustrate(drawing, wired, 'Tetikus', weight: 0).png,
      isNot(orderedEquals(art.png)),
    );
    for (final width in [.0, .45, 1.0]) {
      final pixels = drawing.draw(Motif.mouse, width, 1);
      expect(pixels[11 * grid + 12], PaintId.glint.index);
      expect(pixels[12 * grid + 13], PaintId.accent.index);
      expect(pixels[14 * grid + 16], PaintId.ink.index);
    }
    expect(im.decodePng(art.png)!.getPixel(0, 0).a, 0);
    expect(im.decodePng(splashArt(art.png))!.width, 80);
  });

  test('unknown objects retain interior holes and contrasting parts', () {
    Sprite make({bool hole = false, bool stripe = false}) {
      final image = mouseCrop(red: true);
      for (final p in image) {
        if (hole && (p.x - 112).abs() < 25 && (p.y - 128).abs() < 32) {
          p.setRgb(198, 208, 220);
        } else if (stripe && (p.x - 112).abs() < 44 && (p.y - 128).abs() < 15) {
          p.setRgb(242, 238, 223);
        }
      }
      return illustrate(drawing, observe(segment(image))!, 'Benda baru');
    }

    final solid = make(), hole = make(hole: true), accent = make(stripe: true);
    expect(hole.motif, isNull);
    expect(im.decodePng(solid.png)!.getPixel(16, 16).a, 255);
    expect(im.decodePng(hole.png)!.getPixel(16, 16).a, 0);
    expect(accent.png, isNot(orderedEquals(solid.png)));
    expect(accent.accent, 'putih');
  });

  test('unseen silhouettes render in both styles without a class label', () {
    final images = <String>{};
    for (final name in subjects) {
      final ref = observe(segment(sampleCrop(name)))!;
      final result = illustrate(drawing, ref, name);
      final soft = illustrate(drawing, ref, 'Benda', shaded: false);
      expect(result.motif, isNull);
      expect(result.png, orderedEquals(illustrate(drawing, ref, 'Benda').png));
      expect(result.png, isNot(orderedEquals(soft.png)));
      expect(
        im.decodePng(result.png)!.where((p) => p.a == 255).length,
        greaterThan(60),
      );
      images.add(result.png.toString());
    }
    expect(images, hasLength(subjects.length));
  });
  for (final unknown in [false, true]) {
    testWidgets(
      unknown ? 'save an unnamed scan without a guessed class' : 'confirm mouse, change drawing and save only the transparent stencil',
      (t) async {
        t.view.physicalSize = const Size(390, 950);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final g = Game(Memory(), sensor: FakeSteps());
        await g.rename('Kiki');
        await g.skip();
        await t.pumpWidget(
          MaterialApp(
            home: Scanner(
              g,
              devices: () async => [],
              recognizer: TestRecognizer(unknown ? [] : [673]),
            ),
          ),
        );
        await t.pumpAndSettle();
        final lens = t.widget<Lens>(find.byType(Lens));
        lens.shutter();
        await t.pump();
        await t.runAsync(
          () => lens.captured(
            im.encodeJpg(unknown ? sampleCrop('Gembok') : mouseCrop()),
          ),
        );
        await t.pumpAndSettle();
        final button = t.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'kenali benda'),
        );
        await t.runAsync(
          () => (button.onPressed! as Future<void> Function())(),
        );
        await t.pumpAndSettle();
        if (unknown) {
          await tap(t, find.text('gambar dari bentuk tanpa nama'));
          await t.pumpAndSettle();
          expect(find.text('gaya nemu'), findsNothing);
          await tap(t, find.text('lembut'));
          await t.enterText(find.byType(TextField).first, 'Gembok emas');
          await tap(t, find.text('bawa pulang'));
          await t.pumpAndSettle();
          expect(g.scans.single.label, 'Gembok emas');
          expect(g.scans.single.scan!['illustration'], 'silhouette');
          expect(t.takeException(), isNull);
          return;
        }
        expect(find.text('tetikus'), findsOneWidget);
        await tap(t, find.text('betul, gambar ulang'));
        await t.pumpAndSettle();
        expect(find.text('jenis tetikus'), findsOneWidget);
        await tap(t, find.text('ikuti siluet'));
        expect(find.text('jenis tetikus'), findsNothing);
        await tap(t, find.text('lembut'));
        await tap(t, find.text('tegas'));
        await tap(t, find.text('gaya nemu'));
        await tap(t, find.text('berkabel'));
        await tap(t, find.text('bawa pulang'));
        await t.pumpAndSettle();
        final item = g.scans.single;
        expect(item.scan!['illustration'], 'mouse');
        expect(item.slot, 1);
        final png = im.decodePng(item.png!)!;
        expect(png.width, side);
        expect(item.scan!['cable'], true);
        expect(png.getPixel(0, 0).a, 0);
        expect(png.getPixel(side ~/ 2, side ~/ 2).a, 255);
        expect(t.takeException(), isNull);
      },
    );
  }
}

void main() {
  mouseTests();
  testWidgets(
    'camera unavailable, cancel keeps walk, correct AI and save a photo once',
    (t) async {
      t.view.physicalSize = const Size(390, 950);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final sensor = FakeSteps();
      final g = Game(Memory(), sensor: sensor);
      await g.rename('Kiki');
      await g.skip();
      await g.start(0, walk: true);
      final session = g.active!.id;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scanner(
                      g,
                      devices: () async =>
                          throw PlatformException(code: 'denied'),
                      recognizer: const TestRecognizer([883, 725]),
                    ),
                  ),
                ),
                child: const Text('Scan'),
              ),
            ),
          ),
        ),
      );
      await tap(t, find.text('Scan'));
      await t.pumpAndSettle();
      expect(find.textContaining('kamera belum tersedia'), findsOneWidget);
      await tap(t, find.text('batal'));
      expect(g.scans, isEmpty);
      await tap(t, find.text('Scan'));
      final lens = t.widget<Lens>(find.byType(Lens));
      lens.shutter();
      await t.pump();
      await t.runAsync(() async {
        await lens.captured(im.encodeJpg(cup(true)));
      });
      await t.pumpAndSettle();
      final analyze = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'kenali benda'),
      );
      await t.runAsync(() async {
        await (analyze.onPressed! as Future<void> Function())();
      });
      await t.pumpAndSettle();
      expect(find.textContaining('kiki · kayaknya ini vas'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'Cangkir');
      await tap(t, find.text('betul, gambar ulang'));
      await t.pumpAndSettle();
      expect(find.text('kamu nemu sesuatu!'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Cangkir Hujan');
      await t.enterText(find.byType(TextField).last, 'Berteduh di kedai');
      await tap(t, find.text('bawa pulang'));
      await t.pumpAndSettle();
      expect(g.scans.single.label, 'Cangkir Hujan');
      expect(g.scans.single.slot, 1);
      expect(g.scans.single.scan!['illustration'], 'cup');
      expect(g.scans.single.scan!['story'], contains('Berteduh di kedai'));
      expect(g.scans.single.pin, isNull);
      expect(g.active!.id, session);
      expect(sensor.live, isTrue);
      expect(g.bond, 0);
      expect(g.active!.steps, 0);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('each cup opens its own memory from the desk', (t) async {
    final g = Game(Memory(), sensor: FakeSteps());
    await g.rename('Miu');
    await g.skip();
    await g.motion();
    await t.pumpWidget(Nemu(g));
    for (final blue in [true, false]) {
      final item = souvenir(blue);
      await g.collect(item);
      await g.place(item);
      await t.pumpAndSettle();
      final r = t.getRect(find.byType(Room));
      await t.tapAt(
        r.topLeft + RoomLayout.project(artBounds(item), r.size).center,
      );
      await t.pumpAndSettle();
      final story = find.text((item.scan!['story'] as String).toLowerCase());
      expect(story, findsOneWidget);
      Navigator.pop(t.element(story));
      await t.pumpAndSettle();
    }
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'no permission request on opening Explore, walk offline with no fixes',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final gps = Gps(), g = Game(Memory(), sensor: gps);
      await g.rename('Miu');
      await g.skip();
      await g.motion();
      await t.pumpWidget(Nemu(g));
      await tap(t, find.text('jelajah'));
      await tap(t, find.text('jalan bersama'));
      await tap(t, find.text('rekam rute gps'));
      expect(gps.live, isFalse);
      await tap(t, find.text('mulai rekam'));
      expect(gps.live, isTrue);
      expect(find.text('mencari sinyal gps…'), findsOneWidget);
      await tap(t, find.text('jeda'));
      expect(gps.live, isFalse);
      await tap(t, find.text('lanjutkan'));
      await tap(t, find.text('selesai'));
      expect(gps.live, isFalse);
      await tap(t, find.text('simpan ke jurnal'));
      expect(g.history.single.gps, isTrue);
      expect(g.bond, 0);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'map draws GPS segments and saved markers even when tile requests fail',
    (t) async {
      t.view.physicalSize = const Size(390, 950);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final gps = Gps(), g = Game(Memory(), sensor: gps);
      await g.rename('Miu');
      await g.skip();
      await g.motion();
      await g.start(0, gps: true);
      gps.samples = turn;
      await g.pause();
      await g.resume();
      gps.samples += '13000,13000,2,0.00021,0.00021,4,1.5\n17000,17000,2,0.00027,0.00021,4,1.5\n';
      await g.sync();
      await g.collect(souvenir(true, route: g.active!.id));
      await t.pumpWidget(Nemu(g));
      await t.pump();
      expect(
        t.widget<PolylineLayer>(find.byType(PolylineLayer)).polylines,
        hasLength(2),
      );
      expect(
        t.widget<MarkerLayer>(find.byType(MarkerLayer)).markers,
        hasLength(3),
      );
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      await tap(t, find.text('selesai'));
      expect(find.byTooltip('akhir'), findsOneWidget);
      await tap(t, find.text('simpan ke jurnal'));
      expect(g.history.single.route, hasLength(5));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    },
  );
}
