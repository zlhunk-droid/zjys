import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../db/db_helper.dart';
import '../models/student.dart';
import '../models/time_slot.dart';
import '../models/attendance.dart';

class BackupService {
  final _db = DbHelper.instance;

  Future<void> exportToFile() async {
    final students = await _db.getAllStudentsRaw();
    final slots = await _db.getAllSlotsRaw();
    final attendance = await _db.getAllAttendance();

    final data = {
      'app': 'zejin_art',
      'version': 1,
      'exported_at': DateTime.now().millisecondsSinceEpoch,
      'students': students.map((e) => e.toJson()).toList(),
      'slots': slots.map((e) => e.toJson()).toList(),
      'attendance': attendance.map((e) => e.toJson()).toList(),
    };

    final jsonStr = const JsonEncoder.withIndent('  ').convert(data);
    final dir = await getTemporaryDirectory();
    final file = File(
        '${dir.path}/zejin_art_backup_${DateTime.now().millisecondsSinceEpoch}.json');
    await file.writeAsString(jsonStr);

    await Share.shareXFiles([XFile(file.path)],
        text: '泽锦艺术数据备份，请发送到另一台手机后用"其他应用打开"导入');
  }

  /// 返回导入并合并的条数
  Future<Map<String, int>> importAndMerge() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.isEmpty) {
      throw Exception('未选择文件');
    }
    final path = result.files.first.path;
    if (path == null) throw Exception('无法读取文件路径');

    final content = await File(path).readAsString();
    final data = jsonDecode(content) as Map<String, dynamic>;

    if (data['app'] != 'zejin_art') {
      throw Exception('不是泽锦艺术的备份文件');
    }

    final students = (data['students'] as List)
        .map((e) => Student.fromJson(e as Map<String, dynamic>))
        .toList();
    final slots = (data['slots'] as List)
        .map((e) => TimeSlot.fromJson(e as Map<String, dynamic>))
        .toList();
    final attendance = (data['attendance'] as List)
        .map((e) => Attendance.fromJson(e as Map<String, dynamic>))
        .toList();

    await _db.mergeStudents(students);
    await _db.mergeSlots(slots);
    await _db.mergeAttendance(attendance);

    return {
      'students': students.length,
      'slots': slots.length,
      'attendance': attendance.length,
    };
  }
}
