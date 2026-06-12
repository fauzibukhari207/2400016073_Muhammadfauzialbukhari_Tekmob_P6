import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/report_model.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'pelaporan_lapangan.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE reports(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        imagePath TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        address TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE reports ADD COLUMN address TEXT NOT NULL DEFAULT ""');
    }
  }

  Future<int> insertReport(ReportModel report) async {
    Database db = await instance.database;
    return await db.insert('reports', report.toMap());
  }

  Future<List<ReportModel>> getAllReports() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'reports',
      orderBy: 'id DESC',
    );

    return List.generate(maps.length, (i) {
      return ReportModel.fromMap(maps[i]);
    });
  }

  Future<int> deleteReport(int id) async {
    Database db = await instance.database;
    return await db.delete(
      'reports',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getReportCount() async {
    Database db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) FROM reports');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}