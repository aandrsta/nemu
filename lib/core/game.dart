import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../features/exploration/steps.dart';
import '../features/exploration/track.dart';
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
  int get bond => _history.where((t) => t.finds.isNotEmpty).length;
  Track track = Track();
  List<Keepsake> _scans = [];
  List<Keepsake> get scans => List.unmodifiable(_scans);
  Iterable<Keepsake> onRoute(String id) => _scans.where((f) => f.routeId == id);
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
    yield* _scans;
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
    _scans = await store.scans();
    if (active?.gps == true) {
      await sync();
    } else if (active?.walking == true && !active!.paused) {
      await sync();
    } else if (active != null && !active!.paused) {
      await pause();
    } else if (active?.walking != true) {
      await sensor.clear();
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
    _scans = [];
    track = Track();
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
  Future<bool> start(int zone, {bool walk = false, bool gps = false}) => _run(
    () async {
      walk = walk || gps;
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
        if (gps) 'gps': true,
        'since': now,
        'duration': 0,
        'steps': walk ? 0 : null,
        'paused': walk,
        'finds': <int>[],
        'tiles': <int>[],
      };
      await _commit({'active': t, 'result': null, if (guide == 1) 'guide': 2});
      if (gps) track = Track();
      if (walk) {
        await _resume(first: true);
      }
    },
  );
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
    if (t.gps) {
      if (stop) await sensor.stop();
      final offset = track.offset;
      final s = await sensor.track(offset);
      if (s['id'] != t.id) {
        data['paused'] = true;
        return data;
      }
      if (track.offset == offset) track.append(s['samples'] ?? '');
      data['duration'] = s['elapsed'];
      data['since'] = now;
      data['paused'] = s['active'] != true;
      data['counting'] = s['counting'];
      data['metres'] = track.metres;
      data['steps'] = max(t.steps!, s['steps'] as int);
      if (s['ended'] > 0) {
        data['review'] = true;
        data['end'] = s['ended'];
      }
      _rewards(data);
      return data;
    }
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
        _rewards(data);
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

  void _rewards(Data data) {
    final n = min(maxFinds, (data['steps'] as int) ~/ stepsPerFind);
    while (Trip(data).finds.length < n) {
      _discover(data, Trip(data).finds.length);
    }
  }

  Future<bool> sync() => _run(() async {
    final t = active;
    if (t == null || (t.paused && !t.gps) || !t.walking) {
      return;
    }
    final data = await _sample(t);
    if (data['steps'] != t.steps ||
        data['paused'] != t.paused ||
        data['review'] != t.data['review']) {
      await _commit({'active': data});
    } else if (t.gps) {
      _p = {..._p, 'active': data};
    }
  });
  Future<bool> pause() => _run(() async {
    final t = active;
    if (t != null && !t.paused) {
      await _commit({'active': await _sample(t, stop: true)});
    }
  });
  Future<void> _resume({bool first = false}) async {
    final t = active;
    if (t == null || !t.paused || t.review) {
      return;
    }
    if (t.walking) {
      final problem = t.gps
          ? await sensor.startGps(t.id, t.steps!, t.duration)
          : await sensor.start(t.id, t.steps!);
      if (problem != null) {
        message = problem;
        if (first) {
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
    if (active?.gps == true) {
      await sensor.clear();
      await _unlink(active!.id);
      track = Track();
    } else if (active?.walking == true) {
      await sensor.stop();
    }
    await _commit({'active': null, if (guide == 2 || guide == 3) 'guide': 1});
  });
  Future<bool> review() => _run(() async {
    final t = active;
    if (t == null || !t.gps || t.review) return;
    await sensor.finishGps();
    final data = await _sample(t);
    data['review'] = true;
    data['end'] ??= now;
    await _commit({'active': data});
  });

  // Snapshot the service state at shutter press, including notification pauses.
  Future<(String, int)?> anchor(int time) async {
    final t = active;
    if (t == null || !t.gps || t.paused) return null;
    final offset = track.offset;
    final s = await sensor.track(offset);
    if (s['active'] != true || s['id'] != t.id) return null;
    if (track.offset == offset) track.append(s['samples'] ?? '');
    final index = track.anchor(time, s['segment']);
    return index == null ? null : (t.id, index);
  }

  Future<bool> collect(Keepsake item) => _run(() async {
    if (find(item.key) != null) return;
    await store.saveScan(item);
    _scans.insert(0, item);
  });

  Future<void> _unlink(String id) async {
    await store.removeRoute(id);
    _scans = await store.scans();
  }

  Future<bool> eraseRoute(String id) => _run(() async {
    final index = _history.indexWhere((t) => t.id == id);
    if (index < 0) return;
    await _unlink(id);
    _history[index] = Trip(_history[index].data);
  });

  Future<bool> finish(String id) => _run(() async {
    final t = active;
    if (t == null || t.id != id) {
      return;
    }
    if (t.gps && !t.review) return;
    final data = t.gps ? _clone(t) : await _sample(t, stop: true);
    final draft = Trip(data);
    if (!t.gps && draft.finds.isEmpty) {
      await _commit({'active': null, if (guide == 2) 'guide': 1});
      return;
    }
    final time = clock();
    final intro = t.walking
        ? 'Hari ini kita berjalan ${draft.steps} langkah.'
        : 'Dari rumah, kita menjelajahi ${areas[t.zone]}.';
    final end = Trip({
      ...data,
      'end': data['end'] ?? time.millisecondsSinceEpoch,
      'offset': time.timeZoneOffset.inMinutes,
      'name': name,
      'story': draft.finds.isEmpty
          ? 'Kita berjalan bersama. ${(draft.metres / 1000).toStringAsFixed(2).replaceAll(".", ",")} km tersimpan di halaman ini.'
          : '$intro\n\n${stories.elementAtOrNull(draft.finds.first) ?? "Aku menyimpan temuan hari ini di Tas kita."}',
    }, route: t.gps ? List.of(track.points) : null);
    await _commit({
      'active': null,
      'result': t.gps ? null : id,
      if (guide == 2 || guide == 3) 'guide': 4,
    }, trip: end);
    if (t.gps) {
      track = Track();
      try {
        await sensor.clear();
      } catch (_) {
        message = 'Perjalanan tersimpan. Buka kembali Nemu untuk membersihkan salinan sementara.';
      }
    }
  });
}
