import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/student.dart';
import '../models/time_slot.dart';
import '../models/attendance.dart';

class DbHelper {
  static final DbHelper instance = DbHelper._();
  DbHelper._();

  static Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final path = join(await getDatabasesPath(), 'zejin_art.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE students(
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            join_date TEXT NOT NULL,
            deleted INTEGER DEFAULT 0,
            updated_at INTEGER NOT NULL
          )
        ''');
        await d.execute('''
          CREATE TABLE slots(
            id TEXT PRIMARY KEY,
            weekday INTEGER NOT NULL,
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            name TEXT NOT NULL,
            temporary INTEGER DEFAULT 0,
            date TEXT,
            deleted INTEGER DEFAULT 0,
            updated_at INTEGER NOT NULL
          )
        ''');
        await d.execute('''
          CREATE TABLE attendance(
            id TEXT PRIMARY KEY,
            slot_id TEXT NOT NULL,
            date TEXT NOT NULL,
            student_id TEXT NOT NULL,
            present INTEGER DEFAULT 1,
            deleted INTEGER DEFAULT 0,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  // ---------- 学生 ----------
  Future<void> upsertStudent(Student s) async {
    final d = await db;
    await d.insert('students', s.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Student>> getStudents({bool includeDeleted = false}) async {
    final d = await db;
    final rows = await d.query('students',
        where: includeDeleted ? null : 'deleted = 0',
        orderBy: 'join_date ASC');
    return rows.map((e) => Student.fromMap(e)).toList();
  }

  Future<List<Student>> getDeletedStudents() async {
    final d = await db;
    final rows =
        await d.query('students', where: 'deleted = 1', orderBy: 'updated_at DESC');
    return rows.map((e) => Student.fromMap(e)).toList();
  }

  Future<void> softDeleteStudent(String id, int updatedAt) async {
    final d = await db;
    await d.update('students', {'deleted': 1, 'updated_at': updatedAt},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> restoreStudent(String id, int updatedAt) async {
    final d = await db;
    await d.update('students', {'deleted': 0, 'updated_at': updatedAt},
        where: 'id = ?', whereArgs: [id]);
  }

  // ---------- 时间段 ----------
  Future<void> upsertSlot(TimeSlot s) async {
    final d = await db;
    await d.insert('slots', s.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<TimeSlot>> getSlots() async {
    final d = await db;
    final rows = await d.query('slots',
        where: 'deleted = 0',
        orderBy: 'weekday ASC, start_time ASC');
    return rows.map((e) => TimeSlot.fromMap(e)).toList();
  }

  Future<void> softDeleteSlot(String id, int updatedAt) async {
    final d = await db;
    await d.update('slots', {'deleted': 1, 'updated_at': updatedAt},
        where: 'id = ?', whereArgs: [id]);
  }

  // ---------- 考勤 ----------
  Future<void> upsertAttendance(Attendance a) async {
    final d = await db;
    await d.insert('attendance', a.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Attendance>> getAttendanceBySlotDate(
      String slotId, String date) async {
    final d = await db;
    final rows = await d.query('attendance',
        where: 'slot_id = ? AND date = ? AND deleted = 0',
        whereArgs: [slotId, date]);
    return rows.map((e) => Attendance.fromMap(e)).toList();
  }

  Future<List<Attendance>> getAttendanceByStudent(String studentId) async {
    final d = await db;
    final rows = await d.query('attendance',
        where: 'student_id = ? AND deleted = 0',
        whereArgs: [studentId],
        orderBy: 'date DESC');
    return rows.map((e) => Attendance.fromMap(e)).toList();
  }

  Future<List<Attendance>> getAllAttendance() async {
    final d = await db;
    final rows = await d.query('attendance', orderBy: 'date DESC');
    return rows.map((e) => Attendance.fromMap(e)).toList();
  }

  // ---------- 合并用：取全量（含已删除） ----------
  Future<List<Student>> getAllStudentsRaw() async {
    final d = await db;
    final rows = await d.query('students');
    return rows.map((e) => Student.fromMap(e)).toList();
  }

  Future<List<TimeSlot>> getAllSlotsRaw() async {
    final d = await db;
    final rows = await d.query('slots');
    return rows.map((e) => TimeSlot.fromMap(e)).toList();
  }

  // ---------- 合并逻辑：按 id 合并，updated_at 新的覆盖旧的 ----------
  Future<void> mergeStudents(List<Student> incoming) async {
    final existing = {
      for (final s in await getAllStudentsRaw()) s.id: s
    };
    for (final s in incoming) {
      final old = existing[s.id];
      if (old == null || s.updatedAt > old.updatedAt) {
        await upsertStudent(s);
      }
    }
  }

  Future<void> mergeSlots(List<TimeSlot> incoming) async {
    final existing = {
      for (final s in await getAllSlotsRaw()) s.id: s
    };
    for (final s in incoming) {
      final old = existing[s.id];
      if (old == null || s.updatedAt > old.updatedAt) {
        await upsertSlot(s);
      }
    }
  }

  Future<void> mergeAttendance(List<Attendance> incoming) async {
    final d = await db;
    final rows = await d.query('attendance');
    final existing = {
      for (final r in rows) r['id'] as String: Attendance.fromMap(r)
    };
    for (final a in incoming) {
      final old = existing[a.id];
      if (old == null || a.updatedAt > old.updatedAt) {
        await upsertAttendance(a);
      }
    }
  }
}
