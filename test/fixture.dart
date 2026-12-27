import 'package:nemu/core/catalog.dart';
import 'package:nemu/core/database.dart';
import 'package:nemu/features/exploration/steps.dart';

class Memory implements Store {
  Data data = {};
  final trips = <Trip>[];
  bool fail = false;
  final photos = <Keepsake>[];
  @override
  Future<List<Keepsake>> scans() async => [...photos];
  @override
  Future<void> saveScan(Keepsake item) async {
    photos.insert(0, item);
  }

  @override
  Future<void> removeRoute(String id) async {}
  @override
  Future<(Data, List<Trip>)> load() async => (data, [...trips]);
  @override
  Future<void> write(Data profile, {Trip? trip, bool reset = false}) async {
    if (fail) {
      throw StateError('write');
    }
    if (reset) {
      trips.clear();
    }
    data = profile;
    if (trip != null) {
      trips.insert(0, trip);
    }
  }
}

class FakeSteps extends StepSource {
  String id = '';
  int count = 0;
  bool live = false;
  String? refusal;
  @override
  Future<String?> start(String id, int steps) async {
    this.id = id;
    count = steps;
    live = refusal == null;
    return refusal;
  }

  @override
  Future<void> stop() async {
    live = false;
  }

  @override
  Future<void> clear() async {
    live = false;
    count = 0;
    id = '';
  }

  @override
  Future<(String, int, bool)> read() async => (id, count, live);
}
