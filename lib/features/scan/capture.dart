import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/ui.dart';

// CameraX writes CAP<number>.jpg directly into the app cache. A process kill
// between shutter and read can skip the normal finally block.
Future<void> clearInterruptedPhotos() async {
  try {
    final folder = await getTemporaryDirectory();
    await for (final file in folder.list(followLinks: false)) {
      if (file is File &&
          RegExp(r'^CAP-?\d+\.jpg$').hasMatch(file.uri.pathSegments.last)) {
        await file.delete();
      }
    }
  } on FileSystemException {
    // Cache cleanup will be retried on the next cold start.
  }
}

typedef CameraList = Future<List<CameraDescription>> Function();

class Lens extends StatefulWidget {
  const Lens(
    this.shutter,
    this.captured, {
    this.devices = availableCameras,
    super.key,
  });
  final VoidCallback shutter;
  final Future<void> Function(Uint8List) captured;
  final CameraList devices;
  @override
  State<Lens> createState() => _LensState();
}

class _LensState extends State<Lens> with WidgetsBindingObserver {
  CameraController? camera;
  bool taking = false, failed = false, opening = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    open();
  }

  Future<void> open() async {
    if (opening || camera != null) return;
    opening = true;
    try {
      final devices = await widget.devices();
      if (!mounted) return;
      final lens = devices.firstWhere(
        (d) => d.lensDirection == CameraLensDirection.back,
        orElse: () => devices.first,
      );
      final controller = CameraController(
        lens,
        ResolutionPreset.high,
        enableAudio: false,
      );
      camera = controller;
      await controller.initialize();
    } catch (_) {
      await close();
      failed = true;
    } finally {
      opening = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> close() async {
    final old = camera;
    camera = null;
    await old?.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !opening) {
      close();
    }
    if (state == AppLifecycleState.resumed && !failed) {
      open();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    close();
    super.dispose();
  }

  Future<void> shoot() async {
    if (taking || camera == null) return;
    setState(() => taking = true);
    try {
      widget.shutter();
      final shot = await camera!.takePicture();
      late Uint8List bytes;
      try {
        bytes = await shot.readAsBytes();
      } finally {
        final file = File(shot.path);
        if (await file.exists()) await file.delete();
      }
      if (mounted) widget.captured(bytes);
    } catch (_) {
      if (mounted) {
        setState(() => taking = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto belum berhasil. Coba lagi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Center(
        child: Padding(
          padding: pad,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Kamera belum tersedia. Periksa izin kamera Nemu di pengaturan HP. Kamu tetap bisa menjelajah.',
              ),
              gap,
              ActionBtn('Coba lagi', () {
                setState(() => failed = false);
                open();
              }),
            ],
          ),
        ),
      );
    }
    if (camera?.value.isInitialized != true) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        const Padding(
          padding: pad,
          child: Text(
            'Berhenti dulu, lalu arahkan kamera ke satu benda',
            style: bold,
            textAlign: TextAlign.center,
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: char,
            child: Center(
              child: CameraPreview(
                camera!,
                child: Center(
                  child: FractionallySizedBox(
                    widthFactor: .84,
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: mint, width: 2),
                          borderRadius: corners,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: pad,
          child: ActionBtn(
            taking ? 'Memotret…' : 'Ambil foto',
            taking ? null : shoot,
          ),
        ),
      ],
    );
  }
}
