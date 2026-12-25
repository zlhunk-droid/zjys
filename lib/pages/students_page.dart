import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../db/db_helper.dart';
import '../models/student.dart';

class StudentsPage extends StatefulWidget {
  const StudentsPage({super.key});

  @override
  State<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends State<StudentsPage> {
  final _db = DbHelper.instance;
  List<Student> _students = [];
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _db.getStudents();
    setState(() => _students = list);
  }

  Future<void> _addStudent() async {
    final nameCtrl = TextEditingController();
    final dateCtrl = TextEditingController(
        text: DateFormat('yyyy-MM-dd').format(DateTime.now()));

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加成员'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(labelText: '姓名'),
            ),
            TextField(
              controller: dateCtrl,
              decoration: const InputDecoration(labelText: '加入日期 (YYYY-MM-DD)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
        ],
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await _db.upsertStudent(Student(
        id: _uuid.v4(),
        name: nameCtrl.text.trim(),
        joinDate: dateCtrl.text.trim(),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ));
      _load();
    }
  }

  Future<void> _delete(Student s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('移除成员'),
        content: Text('将「${s.name}」移到回收站？可随时恢复。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('移除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _db.softDeleteStudent(s.id, DateTime.now().millisecondsSinceEpoch);
      _load();
    }
  }

  Future<void> _openRecycleBin() async {
    final deleted = await _db.getDeletedStudents();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) => SizedBox(
          height: 400,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('回收站', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: deleted.isEmpty
                    ? const Center(child: Text('回收站是空的'))
                    : ListView.builder(
                        itemCount: deleted.length,
                        itemBuilder: (_, i) {
                          final s = deleted[i];
                          return ListTile(
                            title: Text(s.name),
                            subtitle: Text('加入日期：${s.joinDate}'),
                            trailing: TextButton(
                              onPressed: () async {
                                await _db.restoreStudent(
                                    s.id, DateTime.now().millisecondsSinceEpoch);
                                setSheetState(() {});
                                _load();
                              },
                              child: const Text('恢复'),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('成员库'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restore_from_trash),
            tooltip: '回收站',
            onPressed: _openRecycleBin,
          ),
        ],
      ),
      body: _students.isEmpty
          ? const Center(child: Text('还没有成员，点右下角添加'))
          : ListView.separated(
              itemCount: _students.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final s = _students[i];
                return ListTile(
                  leading: CircleAvatar(child: Text(s.name.isNotEmpty ? s.name[0] : '?')),
                  title: Text(s.name),
                  subtitle: Text('加入日期：${s.joinDate}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _delete(s),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addStudent,
        child: const Icon(Icons.add),
      ),
    );
  }
}
