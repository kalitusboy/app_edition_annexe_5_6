import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/beneficiaire.dart';

class DatabaseService {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'habitat_rural.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE beneficiaires (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            code TEXT NOT NULL UNIQUE,
            nomPrenom TEXT NOT NULL,
            adresse TEXT NOT NULL,
            numeroCcp TEXT NOT NULL,
            dateDecision TEXT NOT NULL
          )
        ''');
      },
    );
  }

  static Future<Beneficiaire?> searchByLast5(String last5) async {
    final db = await database;
    final result = await db.query(
      'beneficiaires',
      where: 'code LIKE ?',
      whereArgs: ['%$last5'],
      limit: 1,
    );
    if (result.isNotEmpty) return Beneficiaire.fromMap(result.first);
    return null;
  }

  static Future<void> saveBeneficiaire(Beneficiaire b) async {
    final db = await database;
    await db.insert('beneficiaires', b.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
}