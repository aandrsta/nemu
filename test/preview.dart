import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nemu/app.dart';
import 'package:nemu/core/game.dart';

import 'fixture.dart';

void main() {
  testWidgets('preview', (tester) async {
    tSize(tester);
    await tester.runAsync(() async {
      // Widget tests don't normally have access to the OS emoji fallback.
      if (Platform.isWindows) {
        final font = File(
          '${Platform.environment['WINDIR']}/Fonts/seguiemj.ttf',
        );
        if (await font.exists()) {
          final emoji = FontLoader('Segoe UI Emoji')
            ..addFont(font.readAsBytes().then(ByteData.sublistView));
          await emoji.load();
        }
      }
      for (final (family, file) in [
        ('ChakraPetch', 'ChakraPetch-Medium.ttf'),
        ('ChakraPetch', 'ChakraPetch-Bold.ttf'),
        ('Quicksand', 'Quicksand.ttf'),
        ('packages/cupertino_icons/CupertinoIcons', 'CupertinoIcons.ttf'),
        ('MaterialIcons', 'MaterialIcons-Regular.otf'),
      ]) {
        final loader = FontLoader(family)
          ..addFont(
            rootBundle.load(
              file == 'CupertinoIcons.ttf'
                  ? 'packages/cupertino_icons/assets/$file'
                  : family == 'MaterialIcons'
                  ? 'fonts/$file'
                  : 'assets/fonts/$file',
            ),
          );
        await loader.load();
      }
    });
    var hour = 10;
    final g = Game(
      Memory(),
      sensor: FakeSteps(),
      clock: () => DateTime(2026, 12, 26, hour),
    );
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: Nemu(g)));
    Future<void> shot(String name) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        await File('build/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
        img.dispose();
      });
    }

    await shot('welcome');
    await g.rename('Mochi');
    await shot('guide');
    await g.skip();
    await g.start(0);
    await g.reveal(1);
    await g.finish(g.active!.id);
    await g.place(g.collection.first);
    await shot('home');
    hour = 13;
    await tester.pump(const Duration(minutes: 1));
    await shot('noon');
    hour = 17;
    await tester.pump(const Duration(minutes: 1));
    await shot('sunset');
    hour = 22;
    await tester.pump(const Duration(minutes: 1));
    await shot('night');
    hour = 10;
    await tester.pump(const Duration(minutes: 1));
    await tester.tap(find.text('jelajah'));
    await shot('atlas');
    await tester.tap(find.byTooltip('perbesar peta'));
    await shot('overview');
    await tester.tap(
      find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byKey(const ValueKey('site-1')),
      ),
    );
    await tester.pumpAndSettle();
    await shot('locked');
    for (final (tab, name) in [
      ('tas', 'bag'),
      ('jurnal', 'journal'),
      ('dunia', 'world'),
      ('rumah', 'back'),
    ]) {
      await tester.tap(find.text(tab));
      await shot(name);
    }
    await tester.tap(find.byTooltip('pengaturan'));
    await shot('settings');
    await tester.tap(find.text('kembali'));
    await tester.pump();
    await g.start(0);
    await tester.tap(find.text('jelajah'));
    await shot('journey');
    await g.reveal(0);
    await g.reveal(2);
    await g.reveal(4);
    await shot('found');
    await g.finish(g.active!.id);
    await shot('result');
    await g.dismiss();
    await tester.tap(find.text('tas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('inventory');
    await tester.tap(find.textContaining('pasang di').first);
    await shot('compare');
    await tester.tapAt(const Offset(8, 8));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('jelajah'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('site-1')));
    await shot('bay');
    await g.start(1);
    await shot('coast');
    await tester.pumpWidget(const SizedBox());
  });
}

void tSize(WidgetTester t) {
  t.view.physicalSize = const Size(390, 820);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}
