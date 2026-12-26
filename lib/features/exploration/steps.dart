import 'package:flutter/services.dart';

class StepSource {
  const StepSource();
  static const channel = MethodChannel('nemu/steps');
  Future<String?> start(String id, int steps) async {
    try {
      return await channel.invokeMethod<String>('start', {
        'id': id,
        'steps': steps,
      });
    } on PlatformException {
      return 'Sensor belum bisa digunakan. Coba jelajah dari rumah.';
    }
  }

  Future<(String, int, bool)> read() async {
    final s = await channel.invokeMapMethod<String, dynamic>('read');
    return (
      (s?['id'] as String?) ?? '',
      (s?['steps'] as int?) ?? 0,
      s?['active'] == true,
    );
  }

  Future<void> stop() => channel.invokeMethod('stop');
  Future<void> clear() => channel.invokeMethod('clear');
}
