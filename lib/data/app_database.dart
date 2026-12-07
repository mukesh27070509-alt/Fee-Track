import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/student.dart';
import '../utils/format.dart';
import 'storage_access.dart';

/// Single SQLite connection. Lives in Documents/FeesRegistration when access is
/// granted, otherwise in the app's private database folder.
class AppDatabase {
  static const _fileName = 'fees_registration.db';

  Database? _db;
  String _path = '';
  bool _public = false;

  String get path => _path;
  bool get isPublic => _public;
  Database get _d => _db!;

  Future<void> open({required bool publicStorage}) async {
    await close();
    var dir = await getDatabasesPath();
    var usingPublic = false;
    if (publicStorage) {
      try {
        await Directory(StorageAccess.publicDir).create(recursive: true);
        dir = StorageAccess.publicDir;
        usingPublic = true;
      } catch (_) {
        // fall back to private storage
      }
    }
    final file = p.join(dir, _fileName);
    _db = await openDatabase(
      file,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE students(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            class_name TEXT NOT NULL,
            fee_amount REAL NOT NULL,
            due_date TEXT NOT NULL,
            is_paid INTEGER NOT NULL DEFAULT 0,
            paid_on TEXT,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_students_status ON students(is_paid, due_date)');
      },
    );
    _path = file;
    _public = usingPublic;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<List<Student>> all() async {
    final rows = await _d.query('students', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Student.fromMap).toList();
  }

  Future<int> insert(Student s) => _d.insert('students', s.toMap(forInsert: true));

  Future<void> update(Student s) async {
    final values = s.toMap()..remove('id');
    await _d.update('students', values, where: 'id = ?', whereArgs: [s.id]);
  }

  Future<void> delete(int id) async {
    await _d.delete('students', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async {
    await _d.delete('students');
  }

  /// Students whose due date has been crossed go back to "unpaid".
  Future<void> expirePaid(DateTime today) async {
    await _d.rawUpdate(
      'UPDATE students SET is_paid = 0, paid_on = NULL WHERE is_paid = 1 AND due_date < ?',
      [isoDate(today)],
    );
  }

  /// Asks for access, copies the private database to Documents (if none exists there yet) and reopens it.
  Future<bool> switchToPublic() async {
    if (_public) return true;
    if (!await StorageAccess.request()) return false;
    final privatePath = _path;
    try {
      await close();
      await Directory(StorageAccess.publicDir).create(recursive: true);
      final target = p.join(StorageAccess.publicDir, _fileName);
      if (!await File(target).exists() && await File(privatePath).exists()) {
        await File(privatePath).copy(target);
      }
      await open(publicStorage: true);
      return _public;
    } catch (_) {
      await open(publicStorage: false);
      return false;
    }
  }
}
