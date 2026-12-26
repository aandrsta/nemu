import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'catalog.dart';

abstract interface class Store {
  Future<(Data, List<Trip>)> load();
  Future<void> write(Data profile, {Trip? trip, bool reset = false});
}

class LocalStore implements Store {
  LocalStore(this.db);
  final Database db;
  static Future<LocalStore> open({String file = 'nemu.db'}) async {
    final db = await openDatabase(
      '${await getDatabasesPath()}/$file',
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, v) async {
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

  @override
  Future<(Data, List<Trip>)> load() async {
    final rows = await db.query('profile');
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
              'finds': finds[r['id']]!,
            }),
          )
          .toList(),
    );
  }

  @override
  Future<void> write(Data profile, {Trip? trip, bool reset = false}) =>
      db.transaction((tx) async {
        if (reset) {
          await tx.delete('finds');
          await tx.delete('trips');
          await tx.delete('profile');
          return;
        }
        if (trip != null) {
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
