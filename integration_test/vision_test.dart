import 'dart:io';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nemu/features/exploration/steps.dart';
import 'package:nemu/features/exploration/track.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nemu/features/scan/sprite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Bundled model returns ImageNet predictions on Android', (
    tester,
  ) async {
    final rgb = Uint8List(side * side * 3);
    for (var i = 0; i < side * side; i++) {
      final x = i % side, y = i ~/ side;
      final handle = (x - 152) * (x - 152) + (y - 116) * (y - 116);
      final body = x > 43 && x < 150 && y > 50 && y < 180;
      final value = handle < 1156 && handle > 529 ? 200 : 245;
      rgb.setRange(
        i * 3,
        i * 3 + 3,
        body ? [23, 90, 202] : [value, value, value],
      );
    }
    final predictions = await const MethodChannel('nemu/vision')
        .invokeListMethod<int>('classify', rgb);
    expect(predictions, hasLength(5));
    expect(predictions, everyElement(inInclusiveRange(0, 999)));
  });
  if (const bool.fromEnvironment('NEMU_QA')) {
    testWidgets(
      'NemuQA foreground GPS survives camera, screen off and resume',
      (tester) async {
        const channel = StepSource();
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: Text('Nemu QA'))),
        );
        await tester.pumpAndSettle();
        expect(await channel.startGps('qa-walk', 0, 0), isNull);
        addTearDown(channel.clear);
        final controller = CameraController(
          (await availableCameras()).first,
          ResolutionPreset.medium,
          enableAudio: false,
        );
        await controller.initialize();
        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: CameraPreview(controller))),
        );
        await tester.pump(const Duration(seconds: 2));
        final shot = await controller.takePicture();
        final file = File(shot.path);
        try {
          expect(await file.length(), greaterThan(0));
        } finally {
          await file.delete();
        }
        await controller.dispose();
        expect((await channel.read()).$3, isTrue);
        debugPrint('NEMU_QA_CAMERA_OK');
        await Future<void>.delayed(const Duration(seconds: 22));
        final state = await channel.track(0);
        final path = Track()..append(state['samples'] ?? '');
        debugPrint('NEMU_QA_FIXES ${path.points.length}');
        expect(state['active'], isTrue);
        expect(path.points.length, greaterThan(1));
        await channel.stop();
        final paused = await channel.track(0);
        expect(paused['active'], isFalse);
        await Future<void>.delayed(const Duration(seconds: 2));
        expect((await channel.track(0))['elapsed'], paused['elapsed']);
        expect(await channel.startGps('qa-walk', 0, paused['elapsed']), isNull);
        await channel.finishGps();
        expect((await channel.read()).$3, isFalse);
        expect((await channel.track(0))['ended'], greaterThan(0));
      },
    );
  }
}
