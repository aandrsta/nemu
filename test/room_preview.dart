import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:nemu/core/pixels.dart';

void main() {
  testWidgets('three complete sets at rest and in motion', (t) async {
    await t.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final c = ui.Canvas(recorder)..scale(2.5);
      for (int i = 0; i < 6; i++) {
        final zone = i % 3;
        c.save();
        c.translate((i % 3) * 184.0, (i ~/ 3) * 148.0);
        const size = ui.Size(180, 144);
        RoomPainter(i < 3 ? 10 : 20, [
          for (int j = 0; j < 4; j++) zone * 4 + j,
        ]).paint(c, size);
        FriendPainter(0, i >= 3, false, i < 3 ? 0 : 1).paint(c, size);
        c.restore();
      }
      final picture = recorder.endRecording();
      final image = await picture.toImage(1370, 730);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      const file = String.fromEnvironment('ROOM_FILE', defaultValue: 'rooms');
      await File('build/$file.png').writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    });
  });
}
