import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:nemu/core/catalog.dart';
import 'package:nemu/core/database.dart';
import 'package:nemu/core/game.dart';
import 'package:nemu/features/exploration/track.dart';
import 'package:nemu/features/scan/recognition.dart';
import 'package:nemu/features/scan/sprite.dart';
import 'package:nemu/features/scan/drawing_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fixture.dart';

class Gps extends FakeSteps {
  int elapsed = 0, segment = 0, ended = 0;
  String samples = '';
  @override
  Future<String?> startGps(String id, int steps, int elapsed) {
    if (refusal == null) segment++;
    this.elapsed = elapsed;
    ended = 0;
    return start(id, steps);
  }

  @override
  Future<Data> track(int offset) async => {
    'id': id,
    'steps': count,
    'active': live,
    'samples': samples.substring(offset),
    'elapsed': elapsed,
    'ended': ended,
    'segment': segment,
    'counting': true,
  };
  @override
  Future<void> finishGps() async {
    live = false;
    ended = 50000;
  }

  @override
  Future<void> clear() async {
    samples = '';
    await super.clear();
  }
}

const turn =
    '1000,1000,1,0,0,4,1.5\n5000,5000,1,0.000054,0,4,1.5\n9000,9000,1,0.000054,0.000054,4,1.5\n';
im.Image cup(bool blue) {
  final image = im.Image(width: 224, height: 224);
  im.fill(image, color: im.ColorRgb8(150, 120, 100));
  im.drawCircle(
    image,
    x: 157,
    y: 111,
    radius: 40,
    color: im.ColorRgb8(255, 255, 255),
  );
  for (var p in image) {
    final d = (p.x - 157) * (p.x - 157) + (p.y - 111) * (p.y - 111);
    if (d <= 1600 && d > 650) p.setRgb(255, 255, 255);
    if (p.x >= 36 && p.x <= 148 && p.y >= 45 && p.y < 175) {
      p.setRgb(blue ? 12 : 245, 32, blue ? 230 : 10);
    }
  }
  return image;
}

final drawing = DrawingModel(
  File('assets/models/nemu-sprites.bin').readAsBytesSync(),
);
Sprite cupSprite(Cutout cut) => illustrate(drawing, observe(cut)!, 'Cangkir');

Keepsake souvenir(bool blue, {String? route}) {
  final sprite = cupSprite(segment(cup(blue)));
  return Keepsake.scan({
    'id': 'scan-$blue',
    'slot': 1,
    'route': route,
    'pin': route == null ? null : 1,
    'label': blue ? 'Hujan' : 'Senja',
    'color': sprite.color,
    'category': 'Peralatan makan',
    'time': 5000,
    'offset': 420,
    'story': blue ? 'Berteduh di kedai' : 'Cerita merah',
    'friend': 'Mochi',
  }, sprite.png);
}

void main() {
  test(
    'confirmation controls synthesis and two frame styles preserve identity',
    () {
      final sample = observe(segment(cup(true)))!;
      final glasses = illustrate(drawing, sample, 'Kacamata');
      final round = illustrate(
        drawing,
        sample,
        'Kaca mata',
        form: 0,
        weight: 0,
      );
      final square = illustrate(
        drawing,
        sample,
        'Kacamata',
        form: 1,
        weight: 1,
      );
      final mug = illustrate(drawing, sample, 'Cangkir');
      expect(localName(836), 'Kacamata');
      expect(glasses.motif, Motif.glasses);
      expect(mug.motif, Motif.cup);
      expect(round.png, isNot(orderedEquals(square.png)));
      expect(glasses.png, isNot(orderedEquals(mug.png)));
      expect(glasses.color, mug.color);
      final pixels = drawing.draw(Motif.glasses, .34, .62);
      for (final x in [8, 23]) {
        expect(pixels[17 * grid + x], PaintId.glass.index);
      }
      expect(pixels[15 * grid + 15], isNot(PaintId.air.index));
      final novel = illustrate(drawing, sample, 'Gantungan bambu');
      expect(novel.motif, isNull);
      expect(im.decodePng(novel.png)!.getPixel(0, 0).a, 0);
    },
  );

  test('every decoder head draws a bounded sprite with a margin', () {
    for (final kind in Motif.values) {
      for (final point in [0.0, .33, .67, 1.0]) {
        final raster = drawing.draw(kind, point, 1 - point);
        expect(
          raster.where((m) => m > 0).length,
          greaterThan(30),
          reason: kind.name,
        );
        for (int p = 0; p < cells; p++) {
          if (raster[p] != 0) {
            expect(p % grid, inInclusiveRange(2, 29));
            expect(p ~/ grid, inInclusiveRange(2, 29));
          }
        }
      }
    }
  });
  test(
    'actual turns, drift, jumps, bad accuracy, pauses, signal loss and pace',
    () {
      final track = Track()..append(turn);
      expect(track.metres, closeTo(12, .2));
      expect(track.anchor(9900, 1), 2);
      track.append(
        '11000,11000,1,0.00006,0.00006,4,0\n13000,13000,1,0.00006,0.00011,4,0.1\n',
      );
      expect(track.points.length, 3);
      track.append('15000,15000,1,0,0,60,0\n');
      expect(track.anchor(15100, 1), isNull);
      track.append('17000,17000,1,0.5,0.5,5,1.5\n');
      expect(track.points.length, 3);
      track.append(
        '37000,37000,1,0.002,0.002,4,1.5\n39000,39000,2,0,0.003,4,1.5\n',
      );
      expect(track.points.map((p) => p.section), [0, 0, 0, 1, 2]);
      expect(track.metres, closeTo(12, .2));
      expect(track.anchor(47000, 2), isNull);
      expect(track.closest(39000, 3), 3);
      expect(pace(1800000, 2400), '12:30');
      expect(pace(10000, 2), '—');
    },
  );

  test('camera or locked display, notification pause and finish, recovery, no reward', () async {
    final db = Memory(), gps = Gps();
    final g = Game(db, sensor: gps);
    await g.skip();
    gps.refusal = 'Lokasi perkiraan';
    await g.start(0, gps: true);
    expect(g.active, isNull);
    gps.refusal = null;
    await g.start(0, gps: true);
    gps.samples = turn.substring(0, turn.lastIndexOf('9000,9000'));
    final anchor = await g.anchor(8100);
    expect(anchor!.$2, 1);
    // Native service has been running without any polls from Flutter.
    gps.samples = turn;
    gps.elapsed = 9100;
    await gps.stop();
    await g.sync();
    expect(g.track.closest(8100, anchor.$2), 2);
    expect(g.active!.paused, isTrue);
    expect(await g.anchor(9200), isNull);
    await g.resume();
    expect(gps.elapsed, 9100);
    gps.samples += '22000,22000,2,0.0005,0,3,1\n';
    gps.elapsed = 13000;
    await gps.finishGps();
    final h = Game(db, sensor: gps);
    await h.load();
    expect(h.active!.review, isTrue);
    expect(h.track.points.last.section, 1);
    expect(h.track.metres, closeTo(12, .2));
    await h.finish(h.active!.id);
    expect(h.history.single.duration, 13000);
    expect(h.bond, 0);
    expect(h.collection, isEmpty);
    expect(gps.live, isFalse);
    expect(gps.samples, isEmpty);
    await h.start(0, gps: true);
    await h.cancel();
    expect(gps.live, isFalse);
    expect(h.active, isNull);
  });
  test(
    'two transparent sprites, white handle, correction, custom names and slots',
    () {
      final cut = segment(cup(true));
      expect(cut.mask[0], 0);
      expect(cut.mask[111 * side + 190], 1);
      expect(cut.mask[111 * side + 165], 0);
      cut.brush(190, 111, false);
      expect(cut.mask[111 * side + 190], 0);
      cut.brush(190, 111, true);
      final blue = cupSprite(cut), red = cupSprite(segment(cup(false)));
      expect(blue.color, 'biru');
      expect(blue.accent, 'putih');
      expect(red.color, 'merah');
      expect(red.png, isNot(blue.png));
      final decoded = im.decodePng(blue.png)!;
      expect(decoded.width, 32);
      expect(decoded.height, 32);
      expect(decoded.getPixel(0, 0).a, 0);
      expect(localName(504), 'Cangkir');
      expect(suggest('Kerang mutiara', 'melebar').slot, 0);
      expect(suggest('Cangkir', 'melebar').match, isNull);
      expect(suggest('Gantungan kelinci', 'melebar').match, isNull);
    },
  );
  test('schema 1 upgrade, old room, independent scans, duplicate save, route deletion and reopen', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final folder = await Directory.systemTemp.createTemp('nemu_gps_');
    await databaseFactory.setDatabasesPath(folder.path);
    final path = '${folder.path}/nemu.db';
    final old = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE profile(id INTEGER PRIMARY KEY,value TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE trips(id TEXT PRIMARY KEY,value TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE finds(trip TEXT,position INTEGER,item INTEGER NOT NULL,PRIMARY KEY(trip,position))',
        );
        await db.insert('profile', {
          'id': 1,
          'value': jsonEncode({
            'name': 'Mochi',
            'guide': -1,
            'room': {'0': 'old/0'},
          }),
        });
        await db.insert('trips', {
          'id': 'old',
          'value': jsonEncode({
            'id': 'old',
            'tiles': [1],
            'zone': 0,
            'story': 'Lama',
          }),
        });
        await db.insert('finds', {'trip': 'old', 'position': 0, 'item': 0});
      },
    );
    await old.close();
    final gps = Gps();
    var db = await LocalStore.open();
    var g = Game(db, sensor: gps);
    await g.load();
    expect(g.find(g.room['0']!)!.item, 0);
    await g.start(0, gps: true);
    final id = g.active!.id;
    gps.samples = turn;
    await g.sync();
    final blue = souvenir(true, route: id), red = souvenir(false);
    await Future.wait([g.collect(blue), g.collect(blue)]);
    await g.collect(blue);
    await db.saveScan(blue);
    await g.collect(red);
    expect(g.active!.id, id);
    expect(g.active!.steps, 0);
    await g.place(blue);
    await g.place(red);
    expect(g.find(g.room['1']!)!.scan!['story'], 'Cerita merah');
    await g.review();
    await g.finish(id);
    await db.db.close();
    db = await LocalStore.open();
    g = Game(db, sensor: gps);
    await g.load();
    expect(g.history.first.route!.length, 3);
    expect(g.onRoute(id).single.pin, 1);
    expect(g.bond, 1);
    expect(g.scans.length, 2);
    expect(g.history.last.story, 'Lama');
    await g.place(g.find(blue.key)!);
    expect(g.find(g.room['1']!)!.scan!['story'], 'Berteduh di kedai');
    await g.eraseRoute(id);
    expect((await db.load()).$2.first.route, isNull);
    expect(
      (await db.scans()).every((s) => s.pin == null && s.routeId == null),
      isTrue,
    );
    expect(g.collection.length, 3);
    expect(g.room['0'], 'old/0');
    expect(g.find(blue.key)!.png, blue.png);
    await db.db.close();
    await databaseFactory.deleteDatabase(path);
    await folder.delete();
  });
}
