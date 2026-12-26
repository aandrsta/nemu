import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nemu/core/database.dart';
import 'package:nemu/core/game.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fixture.dart';

void main() {
  test(
    'SQLite reopen, atomic receipts, pause, duplication and reset',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final folder = await Directory.systemTemp.createTemp('nemu_db_test_');
      await databaseFactory.setDatabasesPath(folder.path);
      final db = await LocalStore.open();
      final sensor = FakeSteps();
      final g = Game(db, sensor: sensor);
      await g.load();
      await g.rename('Miu');
      await g.skip();
      for (int i = 0; i < 3; i++) {
        await g.start(0);
        for (int j = 0; j < 3; j++) {
          await g.reveal(j);
        }
        await g.finish(g.active!.id);
      }
      await g.place(g.collection.first);
      await g.start(0);
      await g.reveal(3);
      await g.pause();
      final before = g.history.last;
      await expectLater(
        db.write({'name': 'Error'}, trip: before),
        throwsA(isA<DatabaseException>()),
      );
      await db.db.close();
      final reopened = await LocalStore.open();
      final h = Game(reopened, sensor: sensor);
      await h.load();
      expect(h.name, 'Miu');
      expect(h.bond, 3);
      expect(h.active!.paused, true);
      expect(h.active!.tiles, [3]);
      expect(h.history.last.story, before.story);
      expect(h.room, g.room);
      expect(h.collection.length, 9);
      expect(h.collection.map((f) => f.key).toSet().length, 9);
      await h.reset();
      expect((await reopened.load()).$2, isEmpty);
      await reopened.db.close();
      await databaseFactory.deleteDatabase('${folder.path}/nemu.db');
      await folder.delete();
    },
  );
}
