import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nemu/app.dart';
import 'package:nemu/core/game.dart';

import 'fixture.dart';

Future<void> tap(WidgetTester t, Finder target) async {
  for (int i = 0; i < 5 && target.evaluate().isEmpty; i++) {
    await t.drag(find.byType(ListView).first, const Offset(0, -170));
    await t.pump(const Duration(milliseconds: 240));
  }
  expect(target, findsWidgets);
  await t.ensureVisible(target.first);
  await t.pump();
  await t.tap(target.first);
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
  await t.pump();
}

void main() {
  testWidgets('keyboard, name length, quiet mode and local time', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var date = DateTime(2026, 1, 1, 7);
    final g = Game(Memory(), sensor: FakeSteps(), clock: () => date);
    await t.pumpWidget(Nemu(g));
    await t.drag(find.byType(ListView), const Offset(0, -220));
    await t.pump(const Duration(milliseconds: 400));
    await t.ensureVisible(find.byType(EditableText));
    await t.enterText(find.byType(EditableText), '  ');
    await t.pump();
    expect(
      t
          .widget<FilledButton>(
            find.byWidgetPredicate((w) => w is FilledButton),
          )
          .onPressed,
      isNull,
    );
    t.view.viewInsets = const FakeViewPadding(bottom: 240);
    await t.enterText(find.byType(EditableText), 'ABCDEFGHIJKLMNOPQ');
    await t.pump();
    await t.testTextInput.receiveAction(TextInputAction.done);
    t.view.resetViewInsets();
    await t.pump();
    expect(g.name, 'ABCDEFGHIJKLMNOP');
    expect(find.text('Pagi'), findsOneWidget);
    await g.motion();
    date = DateTime(2026, 1, 1, 22);
    await t.pump(const Duration(minutes: 1));
    expect(find.text('Malam'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('map previews locked sites, then lets the player enter the bay', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final g = Game(Memory(), sensor: FakeSteps());
    await g.rename('Mochi');
    await g.skip();
    await t.pumpWidget(Nemu(g));
    await tap(t, find.text('Jelajah'));
    await tap(t, find.byTooltip('Perbesar peta'));
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tap(
      t,
      find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byKey(const ValueKey('site-1')),
      ),
    );
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(find.text('TERKUNCI'), findsOneWidget);
    expect(find.text('Jelajah dari rumah'), findsNothing);
    expect(g.active, isNull);
    for (int i = 0; i < 2; i++) {
      await g.start(0);
      await g.reveal(i);
      await g.finish(g.active!.id);
      await g.dismiss();
    }
    await t.pump();
    await tap(t, find.byKey(const ValueKey('site-2')));
    expect(find.text('TERKUNCI'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('site-1')));
    await tap(t, find.text('Jelajah dari rumah'));
    expect(g.active!.zone, 1);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  for (final size in [const Size(320, 568), const Size(390, 840)]) {
    testWidgets('guided first memory $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final g = Game(Memory(), sensor: FakeSteps());
      await t.pumpWidget(Nemu(g));
      for (final action in [
        'Mulai berteman',
        'Coba bersama Mochi',
        'Jelajah dari rumah',
      ]) {
        await tap(t, find.text(action));
      }
      await tap(t, find.bySemanticsLabel('Buka petak kuning'));
      for (final action in [
        'Bawa pulang',
        'Taruh di jendela',
        'Baca kenangan',
      ]) {
        await tap(t, find.text(action));
      }
      expect(g.guide, -2);
      expect(g.collection.length, 1);
      await tap(t, find.text('Kembali ke kamar'));
      for (final tab in ['Tas', 'Dunia', 'Jurnal', 'Jelajah', 'Rumah']) {
        await tap(t, find.text(tab));
      }
      await tap(t, find.byTooltip('Pengaturan'));
      await tap(t, find.text('Cara bermain'));
      expect(find.text('Bunga di jendela'), findsOneWidget);
      expect(g.bond, 1);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('resume or skip, text scaling', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final g = Game(Memory(), sensor: FakeSteps());
    await g.rename('Mochi');
    await g.accept();
    await g.start(0);
    await t.pumpWidget(Nemu(g));
    await tap(t, find.text('Lanjutkan panduan'));
    await tap(t, find.text('Lewati panduan'));
    expect(g.active, isNotNull);
    expect(g.guide, -1);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
