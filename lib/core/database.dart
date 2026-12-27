import 'dart:convert';
import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import '../features/exploration/track.dart';
import 'catalog.dart';

abstract interface class Store {
  Future<(Data, List<Trip>)> load();
  Future<void> write(Data profile, {Trip? trip, bool reset = false});
  Future<List<Keepsake>> scans();
  Future<void> saveScan(Keepsake item);
  Future<void> removeRoute(String id);
}

class LocalStore implements Store {
  LocalStore(this.db);
  final Database db;
  static Future<LocalStore> open({String file = 'nemu.db'}) async {
    final db = await openDatabase(
      '${await getDatabasesPath()}/$file',
      version: 2,
      onUpgrade: (db, old, v) async {
        if (old < 2) await _upgrade(db);
      },
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        await db.rawQuery('PRAGMA secure_delete = ON');
      },
      onCreate: (db, v) async {
        await _upgrade(db);
        await db.execute(
          'CREATE TABLE profile(id INTEGER PRIMARY KEY CHECK(id=1), value TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE trips(id TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE finds(trip TEXT REFERENCES trips(id), position INTEGER, item INTEGER NOT NULL, PRIMARY KEY(trip,position))',
        );
      },
    );
    return LocalStore(db);
  }

  static Future<void> _upgrade(Database db) async {
    await db.execute(
      'CREATE TABLE routes(id TEXT PRIMARY KEY, points TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE scans(id TEXT PRIMARY KEY, value TEXT NOT NULL, png BLOB NOT NULL, route TEXT, pin INTEGER)',
    );
  }

  @override
  Future<List<Keepsake>> scans() async => [
    for (final row in await db.query('scans', orderBy: 'rowid DESC'))
      Keepsake.scan({
        ...jsonDecode(row['value'] as String) as Data,
        'route': row['route'],
        'pin': row['pin'],
      }, row['png'] as Uint8List),
  ];
  @override
  Future<void> saveScan(Keepsake item) async {
    final data = {...item.scan!}
      ..remove('route')
      ..remove('pin');
    await db.insert('scans', {
      'id': item.key,
      'value': jsonEncode(data),
      'png': item.png,
      'route': item.routeId,
      'pin': item.pin,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  @override
  Future<void> removeRoute(String id) => db.transaction((tx) async {
    await tx.update(
      'scans',
      {'pin': null, 'route': null},
      where: 'route=?',
      whereArgs: [id],
    );
    await tx.delete('routes', where: 'id=?', whereArgs: [id]);
  });

  @override
  Future<(Data, List<Trip>)> load() async {
    final rows = await db.query('profile');
    final routes = <String, List<Fix>>{
      for (final row in await db.query('routes'))
        row['id'] as String: [
          for (final p in jsonDecode(row['points'] as String)) Fix.decode(p),
        ],
    };
    final trips = await db.query('trips', orderBy: 'rowid DESC');
    final finds = <String, List<int>>{};
    for (final f in await db.query('finds', orderBy: 'position')) {
      (finds[f['trip'] as String] ??= []).add(f['item'] as int);
    }
    return (
      rows.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(rows.single['value'] as String) as Data,
      trips
          .map(
            (r) => Trip({
              ...jsonDecode(r['value'] as String) as Data,
              'finds': finds[r['id']] ?? <int>[],
            }, route: routes[r['id']]),
          )
          .toList(),
    );
  }

  @override
  Future<void> write(Data profile, {Trip? trip, bool reset = false}) =>
      db.transaction((tx) async {
        if (reset) {
          await tx.delete('routes');
          await tx.delete('scans');
          await tx.delete('finds');
          await tx.delete('trips');
          await tx.delete('profile');
          return;
        }
        if (trip != null) {
          if (trip.route case final points?) {
            await tx.insert('routes', {
              'id': trip.id,
              'points': jsonEncode(points.map((p) => p.encode()).toList()),
            });
          }
          final summary = {...trip.data}..remove('finds');
          await tx.insert('trips', {
            'id': trip.id,
            'value': jsonEncode(summary),
          });
          for (final (i, item) in trip.finds.indexed) {
            await tx.insert('finds', {
              'trip': trip.id,
              'position': i,
              'item': item,
            });
          }
        }
        await tx.insert('profile', {
          'id': 1,
          'value': jsonEncode(profile),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      });
}
