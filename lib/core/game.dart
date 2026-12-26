import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../features/exploration/steps.dart';
import 'catalog.dart';
import 'database.dart';

class Game extends ChangeNotifier {
  Game(
    this.store, {
    this.sensor = const StepSource(),
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;
  final Store store;
  final StepSource sensor;
  final DateTime Function() clock;
  Data _p = {};
  List<Trip> _history = [];
  List<Trip> get history => List.unmodifiable(_history);
  int get bond => _history.length;
  String get name => _p['name'] ?? '';
  bool get quiet => _p['quiet'] ?? false;
  int get guide =>
      _p['guide'] ?? 0; // 0 welcome, 1–5 playing, -1 skipped, -2 finished
  Trip? get active => _p['active'] == null ? null : Trip(_p['active']);
  Trip? get result => _p['result'] == null
      ? null
      : history.where((t) => t.id == _p['result']).firstOrNull;
  Map<String, String> get room => Map<String, String>.from(_p['room'] ?? {});
  Iterable<Keepsake> get collection sync* {
    for (final t in _history) {
      for (int i = 0; i < t.finds.length; i++) {
        yield Keepsake(t, i);
      }
    }
  }

  Keepsake? find(String key) =>
      collection.where((f) => f.key == key).firstOrNull;
  bool placed(Keepsake f) => room.containsValue(f.key);
  Set<int> opened(int zone) => {
    for (final t in _history)
      if (t.zone == zone) ...t.tiles,
  };
  int get now => clock().millisecondsSinceEpoch;
  bool busy = false;
  String? message;
  bool _disposed = false;
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void refresh() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> load() async {
    final saved = await store.load();
    _p = saved.$1;
    _history = saved.$2;
    if (active?.walking == true && !active!.paused) {
      await sync();
    } else if (active != null && !active!.paused) {
      await pause();
    } else if ((await sensor.read()).$3) {
      await sensor.stop();
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (busy || _disposed) {
      return false;
    }
    busy = true;
    try {
      await action();
      return true;
    } catch (e) {
      message = 'Progres belum tersimpan. Coba lagi.';
      return false;
    } finally {
      busy = false;
      refresh();
    }
  }

  Future<void> _commit(Data changes, {Trip? trip}) async {
    final p = {..._p, ...changes};
    await store.write(p, trip: trip);
    _p = p;
    if (trip != null) {
      _history.insert(0, trip);
    }
  }

  Future<bool> rename(String value) => _run(() async {
    if (value.trim().isEmpty) {
      throw ArgumentError();
    }
    await _commit({'name': value.trim()});
  });
  Future<bool> motion() => _run(() => _commit({'quiet': !quiet}));
  Future<bool> skip() => _run(() => _commit({'guide': -1}));
  Future<bool> accept() => _run(() => _commit({'guide': 1}));
  Future<bool> readStory(Trip trip) => _run(() async {
    if (guide == 5 && trip.id == _history.last.id) {
      await _commit({'guide': -2});
    }
  });
  Future<bool> dismiss() => _run(() => _commit({'result': null}));
  Future<bool> reset() => _run(() async {
    await sensor.clear();
    await store.write({}, reset: true);
    _p = {};
    _history = [];
  });
  Future<bool> place(Keepsake f, {bool remove = false}) => _run(() async {
    if (find(f.key) == null) {
      return;
    }
    final r = room;
    if (remove) {
      if (placed(f)) {
        r.remove('${f.slot}');
      }
    } else {
      r['${f.slot}'] = f.key;
    }
    final guided = guide == 4 || guide == 5;
    await _commit({
      'room': r,
      'result': null,
      if (guided) 'guide': r['0'] == _history.last.copy(0) ? 5 : 4,
    });
  });
  Data _clone(Trip trip) => jsonDecode(jsonEncode(trip.data));
  Future<bool> start(int zone, {bool walk = false}) => _run(() async {
    if (active != null ||
        zone < 0 ||
        zone >= areas.length ||
        bond < thresholds[zone]) {
      return;
    }
    final seed = Random().nextInt(1 << 30);
    final id = '$now-$seed';
    final t = <String, dynamic>{
      'id': id,
      'seed': seed,
      'catalog': 1,
      'zone': zone,
      'since': now,
      'duration': 0,
      'steps': walk ? 0 : null,
      'paused': walk,
      'finds': <int>[],
      'tiles': <int>[],
    };
    await _commit({'active': t, 'result': null, if (guide == 1) 'guide': 2});
    if (walk) {
      await _resume();
    }
  });
  void _discover(Data data, int tile) {
    final t = Trip(data);
    final seen = collection.map((f) => f.item).toSet()..addAll(t.finds);
    final pool = List.generate(4, (i) => t.zone * 4 + i);
    final fresh = pool.where((i) => !seen.contains(i)).toList();
    final choices = fresh.isEmpty ? pool : fresh;
    final item = bond == 0 && t.finds.isEmpty
        ? 0
        : choices[Random((data['seed'] as int) + t.finds.length)
              .nextInt(choices.length)];
    data['finds'] = [...t.finds, item];
    data['tiles'] = [...t.tiles, tile];
  }

  Future<bool> reveal(int tile) => _run(() async {
    final t = active;
    if (t == null ||
        t.walking ||
        t.paused ||
        tile < 0 ||
        tile >= 6 ||
        t.tiles.contains(tile) ||
        t.finds.length >= maxFinds ||
        guide == 3) {
      return;
    }
    final data = _clone(t);
    _discover(data, tile);
    await _commit({'active': data, if (guide == 2) 'guide': 3});
  });
  Future<Data> _sample(Trip t, {bool stop = false}) async {
    final data = _clone(t);
    if (t.paused) {
      return data;
    }
    var pause = stop;
    if (t.walking) {
      if (stop) {
        await sensor.stop();
      }
      final (id, total, running) = await sensor.read();
      if (id == t.id) {
        data['steps'] = max(total, t.steps!);
        final n = min(maxFinds, (data['steps'] as int) ~/ stepsPerFind);
        while (Trip(data).finds.length < n) {
          _discover(data, Trip(data).finds.length);
        }
      }
      if (running && id != t.id) {
        await sensor.stop();
      }
      pause = pause || id != t.id || !running;
    }
    if (pause) {
      data['duration'] = t.elapsed(now);
      data['paused'] = true;
    }
    return data;
  }

  Future<bool> sync() => _run(() async {
    final t = active;
    if (t == null || t.paused || !t.walking) {
      return;
    }
    final data = await _sample(t);
    if (data['steps'] != t.steps || data['paused'] == true) {
      await _commit({'active': data});
    }
  });
  Future<bool> pause() => _run(() async {
    final t = active;
    if (t != null && !t.paused) {
      await _commit({'active': await _sample(t, stop: true)});
    }
  });
  Future<void> _resume() async {
    final t = active;
    if (t == null || !t.paused) {
      return;
    }
    if (t.walking) {
      final problem = await sensor.start(t.id, t.steps!);
      if (problem != null) {
        message = problem;
        if (t.steps == 0) {
          await _commit({'active': null});
        }
        return;
      }
    }
    try {
      await _commit({
        'active': {...t.data, 'paused': false, 'since': now},
      });
    } catch (_) {
      if (t.walking) {
        await sensor.stop();
      }
      rethrow;
    }
  }

  Future<bool> resume() => _run(_resume);
  Future<bool> cancel() => _run(() async {
    if (active?.walking == true) {
      await sensor.stop();
    }
    await _commit({'active': null, if (guide == 2 || guide == 3) 'guide': 1});
  });
  Future<bool> finish(String id) => _run(() async {
    final t = active;
    if (t == null || t.id != id) {
      return;
    }
    final data = await _sample(t, stop: true);
    final draft = Trip(data);
    if (draft.finds.isEmpty) {
      await _commit({'active': null, if (guide == 2) 'guide': 1});
      return;
    }
    final time = clock();
    final intro = t.walking
        ? 'Hari ini kita berjalan ${draft.steps} langkah.'
        : 'Dari rumah, kita menjelajahi ${areas[t.zone]}.';
    final end = Trip({
      ...data,
      'end': time.millisecondsSinceEpoch,
      'offset': time.timeZoneOffset.inMinutes,
      'name': name,
      'story':
          '$intro\n\n${stories.elementAtOrNull(draft.finds.first) ?? "Aku menyimpan temuan hari ini di Tas kita."}',
    });
    await _commit({
      'active': null,
      'result': id,
      if (guide == 2 || guide == 3) 'guide': 4,
    }, trip: end);
  });
}
