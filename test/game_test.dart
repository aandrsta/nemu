import 'package:flutter_test/flutter_test.dart';
import 'package:nemu/core/catalog.dart';
import 'package:nemu/core/game.dart';
import 'package:nemu/core/pixels.dart';

import 'fixture.dart';

void main() {
  late Memory db;
  late Game g;
  late FakeSteps sensor;
  setUp(() async {
    db = Memory();
    sensor = FakeSteps();
    g = Game(db, sensor: sensor);
    await g.rename('Mochi');
  });
  test('tutorial recovery, failed write, retry and duplicate return', () async {
    await g.accept();
    await g.start(0);
    await g.reveal(1);
    await g.reveal(1);
    expect(g.guide, 3);
    expect(g.active!.finds, [0]);
    final id = g.active!.id;
    db.fail = true;
    expect(await g.finish(id), false);
    expect(g.history, isEmpty);
    expect(g.active!.id, id);
    db.fail = false;
    await Future.wait([g.finish(id), g.finish(id)]);
    await g.finish(id);
    expect(g.bond, 1);
    expect(g.guide, 4);
    final other = Game(db, sensor: sensor);
    await other.load();
    expect(other.result!.finds, [0]);
    expect(other.result!.steps, isNull);
    await other.place(other.collection.single);
    expect(other.guide, 5);
    expect(other.room.length, 1);
    await other.readStory(other.history.single);
    expect(other.guide, -2);
    await other.rename('Cici');
    expect(other.history.single.name, 'Mochi');
  });
  test('all areas and all copies, swap preserves journal', () async {
    await g.skip();
    await g.start(1);
    expect(g.active, isNull);
    for (final z in [0, 0, 0, 1, 1, 2, 2]) {
      await g.start(z);
      for (int i = 0; i < 5; i++) {
        await g.reveal(i);
      }
      await g.finish(g.active!.id);
    }
    expect(g.collection.length, 21);
    expect(g.collection.map((o) => o.item).toSet().length, items.length);
    expect(artAvailable(), true);
    final both = g.collection.where((o) => o.slot == 0).take(2).toList();
    for (final f in both) {
      await g.place(f);
    }
    expect(g.placed(both.first), false);
    expect(g.placed(both.last), true);
    await g.place(both.last, remove: true);
    expect(g.room, isEmpty);
    await g.reset();
    expect(g.name, '');
    expect(db.trips, isEmpty);
  });
  test('counter ranges, pauses, restart, service stop, cancellation', () async {
    await g.skip();
    await g.start(0, walk: true);
    sensor.count = 249;
    await g.sync();
    expect(g.active!.finds, isEmpty);
    sensor.count = 250;
    await g.pause();
    expect(sensor.live, false);
    sensor.count = 800;
    await g.resume();
    expect(sensor.count, 250);
    sensor.count = 500;
    await g.sync();
    expect(g.active!.finds.length, 2);
    await sensor.stop();
    await g.sync();
    expect(g.active!.paused, true);
    await g.finish(g.active!.id);
    expect(g.history.single.steps, 500);
    await g.start(0, walk: true);
    sensor.count = 1200;
    await g.sync();
    expect(g.active!.finds.length, 3);
    await g.cancel();
    expect(sensor.live, false);
    expect(g.bond, 1);
  });
  test('refusal and empty trip leave no empty story', () async {
    await g.skip();
    sensor.refusal = 'no sensor';
    await g.start(0, walk: true);
    expect(g.active, isNull);
    expect(g.message, isNotNull);
    await g.start(0);
    await g.finish(g.active!.id);
    expect(g.collection, isEmpty);
    expect(g.history, isEmpty);
  });
}

bool artAvailable() =>
    decorationSizes.length == items.length &&
    stories.length == items.length &&
    items.length == slots.length * areas.length;
