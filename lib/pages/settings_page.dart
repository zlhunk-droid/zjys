import 'package:flutter/material.dart';
import '../services/backup_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _backup = BackupService();
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      await _backup.exportToFile();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('导出失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final result = await _backup.importAndMerge();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '已合并：成员 ${result['students']}，课程 ${result['slots']}，考勤 ${result['attendance']}'),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('导入失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('数据备份与同步',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('导出数据'),
            subtitle: const Text('生成备份文件，可发送到微信或另一台手机'),
            onTap: _busy ? null : _export,
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('导入并合并数据'),
            subtitle: const Text('选择备份文件，与当前数据合并，不会覆盖'),
            onTap: _busy ? null : _import,
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('使用说明',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '1. 两台手机分别导出备份。\n'
              '2. 在 A 手机导出后，通过微信发送给 B 手机。\n'
              '3. B 手机点开文件 → 用其他应用打开 → 泽锦艺术 → 自动导入合并。\n'
              '4. 同样反向操作一次，两台手机数据一致。\n\n'
              '合并规则：按记录 ID 去重，同一条记录取更新时间较新的版本，不会互相覆盖。',
              style: TextStyle(color: Colors.grey, height: 1.6),
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text('泽锦艺术  v1.0.0', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}
