import 'package:flutter_test/flutter_test.dart';
import 'package:nemu/core/game.dart';
import 'package:nemu/core/catalog.dart';

import 'fixture.dart';

void main() {
  test('one month away preserves names, story timestamp and bond', () async {
    var date = DateTime(2026, 1, 7, 8);
    final db = Memory();
    final g = Game(db, sensor: FakeSteps(), clock: () => date);
    await g.rename('  Mochi   ');
    await g.skip();
    await g.start(0);
    await g.reveal(2);
    date = date.add(const Duration(seconds: 10));
    await g.pause();
    date = date.add(const Duration(hours: 10));
    await g.resume();
    date = date.add(const Duration(seconds: 4));
    await g.finish(g.active!.id);
    expect(g.history.single.duration, 14000);
    expect(g.name, 'Mochi');
    final old = g.history.single.date;
    date = date.add(const Duration(days: 31));
    final newGame = Game(db, sensor: FakeSteps(), clock: () => date);
    await newGame.load();
    expect(newGame.bond, 1);
    expect(newGame.history.single.date, old);
    expect(newGame.guide, -1);
  });
  test(
    'cancel guided flower and resume from the same tile before returning',
    () async {
      final db = Memory();
      final g = Game(db, sensor: FakeSteps());
      await g.rename('Miu');
      await g.accept();
      await g.start(0);
      await g.reveal(1);
      await g.cancel();
      expect(g.guide, 1);
      expect(g.collection, isEmpty);
      await g.start(0);
      await g.reveal(1);
      final restored = Game(db, sensor: FakeSteps());
      await restored.load();
      expect(restored.guide, 3);
      expect(restored.active!.tiles, [1]);
      await restored.finish(restored.active!.id);
      expect(restored.guide, 4);
      expect(restored.collection.single.item, 0);
    },
  );
  test(
    'walking reconnect ignores stale totals, resets and repeated results',
    () async {
      final db = Memory();
      final sensor = FakeSteps();
      final g = Game(db, sensor: sensor);
      await g.skip();
      await g.start(0, walk: true);
      sensor.count = stepsPerFind;
      await g.sync();
      final restored = Game(db, sensor: sensor);
      await restored.load();
      expect(restored.active!.paused, isFalse);
      sensor.count = 3;
      await restored.sync();
      expect(restored.active!.steps, stepsPerFind);
      sensor.id = 'old';
      sensor.count = 999;
      await restored.sync();
      expect(restored.active!.paused, isTrue);
      expect(restored.active!.steps, stepsPerFind);
      await restored.finish(restored.active!.id);
      expect(restored.collection.length, 1);
    },
  );
}
