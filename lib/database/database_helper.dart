import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/place.dart';

class DatabaseHelper {
  static final instance = DatabaseHelper._();
  DatabaseHelper._();
  Future<Database>? _opening;
  Future<Database> get database => _opening ??= _open();
  Future<Database> _open() async {
    try {
      return await openDatabase(
        join(await getDatabasesPath(), 'meus_lugares.db'),
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''CREATE TABLE places (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL CHECK(length(trim(name)) >= 3),
            category TEXT NOT NULL CHECK(length(trim(category)) > 0),
            rating INTEGER NOT NULL CHECK(rating BETWEEN 1 AND 5),
            notes TEXT NOT NULL DEFAULT '',
            imagePath TEXT, latitude REAL, longitude REAL)''');
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
              "ALTER TABLE places ADD COLUMN notes TEXT NOT NULL DEFAULT ''",
            );
          }
        },
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<int> insertPlace(Place place) async =>
      (await database).insert('places', place.toMap()..remove('id'));
  Future<List<Place>> getPlaces() async => (await (await database).query(
    'places',
    orderBy: 'id DESC',
  )).map(Place.fromMap).toList();
  Future<Place?> getPlaceById(int id) async {
    final rows = await (await database).query(
      'places',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Place.fromMap(rows.first);
  }

  Future<int> updatePlace(Place place) async {
    if (place.id == null) throw ArgumentError('ID obrigatório');
    return (await database).update(
      'places',
      place.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [place.id],
    );
  }

  Future<int> deletePlace(int id) async =>
      (await database).delete('places', where: 'id = ?', whereArgs: [id]);
}
