// --- 2. DATABASE HELPER ---
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../model/Student.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('students.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE students (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        score INTEGER NOT NULL
      )
    ''');
  }

  Future<void> insertStudent(Student student) async {
    final db = await instance.database;
    await db.insert('students', student.toMap());
  }

  Future<List<Student>> getAllStudents() async {
    final db = await instance.database;
    final result = await db.query('students');
    return result.map((json) => Student(
      id: json['id'] as int?,
      name: json['name'] as String,
      score: json['score'] as int,
    )).toList();
  }
  Future<int> insert(Student student) async {
    final db = await instance.database;
    return await db.insert('students', student.toMap());
  }

  Future<List<Student>> getAll() async {
    final db = await instance.database;
    final result = await db.query('students');
    return result.map((json) => Student(
      id: json['id'] as int?,
      name: json['name'] as String,
      score: json['score'] as int,
    )).toList();
  }

  Future<int> update(Student student) async {
    final db = await instance.database;
    return await db.update('students', student.toMap(), where: 'id = ?', whereArgs: [student.id]);
  }

  Future<int> delete(int id) async {
    final db = await instance.database;
    return await db.delete('students', where: 'id = ?', whereArgs: [id]);
  }
}
