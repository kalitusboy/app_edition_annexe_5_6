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
    final path = join(dbPath, 'habitat_rural_v12.db'); // غيرنا اسم القاعدة لتفادي التعارض

    return await openDatabase(
      path, version: 1,
      onCreate: (db, version) async {
        // جدول المستفيدين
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
        // جدول طلبات الصرف (ملحق 05)
        await db.execute('''
          CREATE TABLE demandes_paiement (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            beneficiaire_code TEXT NOT NULL,
            dateDemande TEXT NOT NULL,
            montant REAL NOT NULL,
            tranche TEXT NOT NULL,
            FOREIGN KEY (beneficiaire_code) REFERENCES beneficiaires (code)
          )
        ''');
        // جدول محاضر المعاينة (ملحق 06)
        await db.execute('''
          CREATE TABLE proces_verbaux (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            beneficiaire_code TEXT NOT NULL,
            dateVisite TEXT NOT NULL,
            numeroPermis TEXT NOT NULL,
            FOREIGN KEY (beneficiaire_code) REFERENCES beneficiaires (code)
          )
        ''');
      },
    );
  }

  // البحث بالرمز الكامل لتفادي التكرار
  static Future<Beneficiaire?> searchByCode(String exactCode) async {
    final db = await database;
    final result = await db.query('beneficiaires', where: 'code = ?', whereArgs: [exactCode], limit: 1);
    if (result.isNotEmpty) return Beneficiaire.fromMap(result.first);
    return null;
  }

  // البحث بآخر 5 أرقام (يعيد قائمة لتفادي الأخطاء)
  static Future<List<Beneficiaire>> searchByLast5(String last5) async {
    final db = await database;
    final result = await db.query('beneficiaires', where: 'code LIKE ?', whereArgs: ['%$last5']);
    return result.map((e) => Beneficiaire.fromMap(e)).toList();
  }

  static Future<void> saveBeneficiaire(Beneficiaire b) async {
    final db = await database;
    await db.insert('beneficiaires', b.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> saveDemande(String code, DateTime date, double montant, String tranche) async {
    final db = await database;
    await db.insert('demandes_paiement', {
      'beneficiaire_code': code,
      'dateDemande': date.toIso8601String(),
      'montant': montant,
      'tranche': tranche,
    });
  }

  static Future<void> savePV(String code, DateTime dateVisite, String permis) async {
    final db = await database;
    await db.insert('proces_verbaux', {
      'beneficiaire_code': code,
      'dateVisite': dateVisite.toIso8601String(),
      'numeroPermis': permis,
    });
  }
}
