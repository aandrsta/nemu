import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nemu/core/pixels.dart';
import 'package:nemu/core/catalog.dart';
import 'package:nemu/core/game.dart';
import 'package:nemu/features/home/home.dart';
import 'package:nemu/features/collection.dart';

import 'fixture.dart';

void main() {
  test('every decoration fits its support throughout the walk', () {
    expect(items.length, sprites.length);
    for (final (id, sprite) in sprites.indexed) {
      final box = RoomLayout.bounds(id);
      expect(
        sprite.every((row) => row.length == sprite.first.length),
        isTrue,
        reason: items[id],
      );
      final support = [
        RoomLayout.sill,
        RoomLayout.desk,
        RoomLayout.floor,
        RoomLayout.wall,
      ][id % 4];
      expect(box.left, greaterThanOrEqualTo(support.left));
      expect(box.right, lessThanOrEqualTo(support.right));
      if (id % 4 < 2) {
        expect(box.bottom, closeTo(support.top, 1));
      } else {
        expect(box.intersect(support), box);
      }
      for (final fixed in [
        const Rect.fromLTRB(102, 13, 115, 32),
        const Rect.fromLTRB(141, 40, 171, 55),
        const Rect.fromLTRB(10, 74, 56, 105),
        const Rect.fromLTRB(70, 29, 75, 59),
      ]) {
        expect(box.overlaps(fixed), false, reason: items[id]);
      }
      for (int frame = 0; frame <= 100; frame++) {
        expect(
          box.overlaps(RoomLayout.petBody(frame / 100)),
          isFalse,
          reason: '${items[id]} frame $frame',
        );
      }
    }
  });
  test(
    '81 combinations have separate, centred touch targets at four widths',
    () {
      for (final width in [252.0, 284.0, 354.0, 564.0]) {
        final view = Size(width, width / RoomLayout.size.aspectRatio);
        for (int arrangement = 0; arrangement < 81; arrangement++) {
          int choice = arrangement;
          final rects = <Rect>[];
          for (int slot = 0; slot < 4; slot++) {
            final item = slot + (choice % 3) * 4;
            choice = choice ~/ 3;
            final rect = RoomLayout.bounds(item);
            final target = RoomLayout.target(rect, view);
            expect(target.width, greaterThanOrEqualTo(48));
            expect(target.height, greaterThanOrEqualTo(48));
            expect(target.intersect(Offset.zero & view), target);
            expect(
              (target.center - RoomLayout.project(rect, view).center).distance,
              lessThan(.001),
            );
            expect(rects.any((r) => r.overlaps(target)), false);
            rects.add(target);
          }
        }
      }
    },
  );
  testWidgets(
    'tap each sprite at its visible centre and compare without changing the room',
    (t) async {
      final g = Game(Memory(), sensor: FakeSteps());
      await g.rename('Mochi');
      await g.skip();
      for (final z in [0, 0, 0, 1, 1, 2, 2]) {
        await g.start(z);
        for (int i = 0; i < 3; i++) {
          await g.reveal(i);
        }
        await g.finish(g.active!.id);
      }
      final selected = <int>[];
      final roomKey = GlobalKey();
      final fixture = MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 284,
              child: ListenableBuilder(
                listenable: g,
                builder: (ctx, child) => Room(
                  g,
                  key: roomKey,
                  tap: () => selected.add(-1),
                  inspect: (o) => selected.add(o.item),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpWidget(fixture);
      for (int z = 0; z < 3; z++) {
        for (int slot = 0; slot < 4; slot++) {
          await g.place(g.collection.firstWhere((o) => o.item == 4 * z + slot));
        }
        await t.pump(const Duration(milliseconds: 1100));
        final room = t.getRect(find.byKey(roomKey));
        for (int slot = 0; slot < 4; slot++) {
          final item = z * 4 + slot;
          final pos = RoomLayout.project(
            RoomLayout.bounds(item),
            room.size,
          ).center;
          await t.tapAt(room.topLeft + pos);
          expect(selected.last, item);
        }
      }
      final saved = g.room;
      preview(roomKey.currentContext!, g, g.collection.last, (_) {});
      await t.pump();
      await t.pump(const Duration(milliseconds: 550));
      await t.ensureVisible(find.text('Saat ini'));
      await t.pump();
      await t.tap(find.text('Saat ini'));
      await t.pump();
      expect(
        t.widgetList<Room>(find.byType(Room)).where((r) => r.preview != null),
        isEmpty,
      );
      await t.tap(find.text('Pratinjau'));
      await t.pump();
      expect(
        t.widgetList<Room>(find.byType(Room)).where((r) => r.preview != null),
        hasLength(1),
      );
      expect(g.room, saved);
      await t.pumpWidget(const SizedBox());
    },
  );
}
