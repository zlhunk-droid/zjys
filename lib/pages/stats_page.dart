import 'package:flutter/material.dart';
import '../db/db_helper.dart';
import '../models/student.dart';
import '../models/attendance.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  final _db = DbHelper.instance;
  List<Student> _students = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _db.getStudents();
    setState(() => _students = list);
  }

  Future<void> _openStudent(Student s) async {
    final records = await _db.getAttendanceByStudent(s.id);
    final presentRecords = records.where((r) => r.present).toList();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (_, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(s.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('加入日期：${s.joinDate}', style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text('总出勤次数：${presentRecords.length}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: presentRecords.isEmpty
                  ? const Center(child: Text('暂无出勤记录'))
                  : ListView.builder(
                      controller: controller,
                      itemCount: presentRecords.length,
                      itemBuilder: (_, i) {
                        final r = presentRecords[i];
                        return ListTile(
                          leading: const Icon(Icons.check_circle, color: Colors.green),
                          title: Text(r.date),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('统计')),
      body: _students.isEmpty
          ? const Center(child: Text('还没有成员'))
          : ListView.separated(
              itemCount: _students.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final s = _students[i];
                return ListTile(
                  leading: CircleAvatar(child: Text(s.name.isNotEmpty ? s.name[0] : '?')),
                  title: Text(s.name),
                  subtitle: Text('加入日期：${s.joinDate}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openStudent(s),
                );
              },
            ),
    );
  }
}
