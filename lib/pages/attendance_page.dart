import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../db/db_helper.dart';
import '../models/student.dart';
import '../models/time_slot.dart';
import '../models/attendance.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  final _db = DbHelper.instance;
  final _uuid = const Uuid();

  DateTime _weekStart = _mondayOf(DateTime.now());
  List<TimeSlot> _slots = [];

  static DateTime _mondayOf(DateTime d) {
    final monday = d.subtract(Duration(days: d.weekday - 1));
    return DateTime(monday.year, monday.month, monday.day);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _db.getSlots();
    setState(() => _slots = list);
  }

  void _changeWeek(int delta) {
    setState(() => _weekStart = _weekStart.add(Duration(days: 7 * delta)));
  }

  Future<void> _addSlot({int? presetWeekday, String? presetDate}) async {
    final nameCtrl = TextEditingController();
    final startCtrl = TextEditingController(text: '09:00');
    final endCtrl = TextEditingController(text: '10:00');
    int weekday = presetWeekday ?? 1;
    bool temporary = presetDate != null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(temporary ? '临时加课' : '添加固定时间段'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: '课程名称'),
              ),
              TextField(
                controller: startCtrl,
                decoration: const InputDecoration(labelText: '开始时间 HH:mm'),
              ),
              TextField(
                controller: endCtrl,
                decoration: const InputDecoration(labelText: '结束时间 HH:mm'),
              ),
              if (!temporary) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: weekday,
                  decoration: const InputDecoration(labelText: '星期'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('周一')),
                    DropdownMenuItem(value: 2, child: Text('周二')),
                    DropdownMenuItem(value: 3, child: Text('周三')),
                    DropdownMenuItem(value: 4, child: Text('周四')),
                    DropdownMenuItem(value: 5, child: Text('周五')),
                    DropdownMenuItem(value: 6, child: Text('周六')),
                    DropdownMenuItem(value: 7, child: Text('周日')),
                  ],
                  onChanged: (v) => setD(() => weekday = v ?? 1),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
          ],
        ),
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await _db.upsertSlot(TimeSlot(
        id: _uuid.v4(),
        weekday: weekday,
        startTime: startCtrl.text.trim(),
        endTime: endCtrl.text.trim(),
        name: nameCtrl.text.trim(),
        temporary: temporary,
        date: presetDate,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ));
      _load();
    }
  }

  Future<void> _deleteSlot(TimeSlot s) async {
    await _db.softDeleteSlot(s.id, DateTime.now().millisecondsSinceEpoch);
    _load();
  }

  Future<void> _openAttendanceSheet(TimeSlot slot, DateTime date) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final students = await _db.getStudents();
    final existing = await _db.getAttendanceBySlotDate(slot.id, dateStr);
    final presentIds = {for (final a in existing) if (a.present) a.studentId};

    final selected = Set<String>.from(presentIds);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.9,
          builder: (_, controller) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${slot.name}  ${slot.startTime}-${slot.endTime}\n$dateStr',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                child: students.isEmpty
                    ? const Center(child: Text('成员库为空，请先添加成员'))
                    : ListView.builder(
                        controller: controller,
                        itemCount: students.length,
                        itemBuilder: (_, i) {
                          final s = students[i];
                          final checked = selected.contains(s.id);
                          return CheckboxListTile(
                            title: Text(s.name),
                            value: checked,
                            onChanged: (v) => setSheet(() {
                              if (v == true) {
                                selected.add(s.id);
                              } else {
                                selected.remove(s.id);
                              }
                            }),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('取消'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final now = DateTime.now().millisecondsSinceEpoch;
                          // 先把该 slot+date 下所有考勤置为 deleted，再写入当前选中的
                          for (final a in existing) {
                            await _db.upsertAttendance(Attendance(
                              id: a.id,
                              slotId: a.slotId,
                              date: a.date,
                              studentId: a.studentId,
                              present: a.present,
                              deleted: true,
                              updatedAt: now,
                            ));
                          }
                          for (final sid in selected) {
                            await _db.upsertAttendance(Attendance(
                              id: _uuid.v4(),
                              slotId: slot.id,
                              date: dateStr,
                              studentId: sid,
                              present: true,
                              updatedAt: now,
                            ));
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('已保存 ${selected.length} 人出勤')),
                            );
                          }
                        },
                        child: const Text('保存考勤'),
                      ),
                    ),
                  ],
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
    final weekDates = List.generate(
        7, (i) => _weekStart.add(Duration(days: i)));
    final monthLabel = DateFormat('yyyy年MM月').format(_weekStart);

    return Scaffold(
      appBar: AppBar(
        title: const Text('考勤'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: '添加固定时间段',
            onPressed: () => _addSlot(),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.blue.shade50,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _changeWeek(-1),
                ),
                Text(monthLabel,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _changeWeek(1),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: 7,
              itemBuilder: (_, i) {
                final date = weekDates[i];
                final weekday = i + 1; // 1-7
                final dateStr = DateFormat('yyyy-MM-dd').format(date);
                final daySlots = _slots
                    .where((s) =>
                        (s.temporary && s.date == dateStr) ||
                        (!s.temporary && s.weekday == weekday))
                    .toList()
                  ..sort((a, b) => a.startTime.compareTo(b.startTime));

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      color: Colors.grey.shade100,
                      child: Row(
                        children: [
                          Text(
                            '周${['一', '二', '三', '四', '五', '六', '日'][i]}  $dateStr',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('临时加课'),
                            onPressed: () =>
                                _addSlot(presetWeekday: weekday, presetDate: dateStr),
                          ),
                        ],
                      ),
                    ),
                    if (daySlots.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('当天暂无课程', style: TextStyle(color: Colors.grey)),
                      )
                    else
                      ...daySlots.map((slot) => Card(
                            margin:
                                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: slot.temporary
                                    ? Colors.orange.shade100
                                    : Colors.blue.shade100,
                                child: Icon(
                                  slot.temporary ? Icons.flash_on : Icons.class_,
                                  color: slot.temporary
                                      ? Colors.orange
                                      : Colors.blue,
                                ),
                              ),
                              title: Text(slot.name),
                              subtitle: Text('${slot.startTime} - ${slot.endTime}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => _deleteSlot(slot),
                              ),
                              onTap: () => _openAttendanceSheet(slot, date),
                            ),
                          )),
                    const Divider(height: 1),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
