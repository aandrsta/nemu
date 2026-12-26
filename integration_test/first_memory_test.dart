import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nemu/core/database.dart';
import 'package:sqflite/sqflite.dart';
import 'package:nemu/core/game.dart';
import 'package:nemu/features/exploration/steps.dart';
import 'package:nemu/app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('SQLite first memory, recovery and step bridge', (t) async {
    final store = await LocalStore.open(file: 'nemu_qa.db');
    await store.write({}, reset: true);
    final g = Game(store);
    await g.load();
    await g.rename('Mochi');
    await g.accept();
    await g.start(0);
    await g.reveal(1);
    final recovered = Game(store);
    await recovered.load();
    expect(recovered.active!.paused, true);
    await recovered.finish(recovered.active!.id);
    await recovered.place(recovered.collection.single);
    await store.db.close();
    final reopened = await LocalStore.open(file: 'nemu_qa.db');
    final h = Game(reopened);
    await h.load();
    expect(h.room.length, 1);
    expect(h.history.single.name, 'Mochi');
    expect(h.guide, 5);
    // A duplicate receipt must roll back the entire profile update.
    await expectLater(
      reopened.write({'name': 'Wrong'}, trip: h.history.single),
      throwsA(isA<DatabaseException>()),
    );
    expect((await reopened.load()).$1['name'], 'Mochi');
    expect((await const StepSource().read()).$3, false);
    await t.pumpWidget(Nemu(h));
    await t.pump();
    expect(find.text('Lanjutkan panduan'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await h.readStory(h.history.single);
    for (var i = 0; i < 2; i++) {
      await h.start(0);
      for (var j = 0; j < 3; j++) {
        await h.reveal(j);
      }
      await h.finish(h.active!.id);
    }
    await h.start(0);
    await h.reveal(4);
    await h.pause();
    await reopened.db.close();
    final saved = await LocalStore.open(file: 'nemu_qa.db');
    final restored = Game(saved);
    await restored.load();
    expect(restored.active!.paused, true);
    expect(restored.active!.tiles, [4]);
    expect(restored.collection.length, 7);
    expect(restored.collection.map((o) => o.item).toSet().length, 4);
    expect(restored.history.last.story, h.history.last.story);
    expect(restored.room, h.room);
    await restored.reset();
    expect((await saved.load()).$2, isEmpty);
    await saved.db.close();
  });
}
