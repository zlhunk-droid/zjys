class TimeSlot {
  final String id; // uuid
  final int weekday; // 1=周一 ... 7=周日
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final String name; // 如"素描基础"
  final bool temporary; // 是否临时加课
  final String? date; // 临时课绑定的具体日期 YYYY-MM-DD，固定课为 null
  final bool deleted;
  final int updatedAt;

  TimeSlot({
    required this.id,
    required this.weekday,
    required this.startTime,
    required this.endTime,
    required this.name,
    this.temporary = false,
    this.date,
    this.deleted = false,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'weekday': weekday,
        'start_time': startTime,
        'end_time': endTime,
        'name': name,
        'temporary': temporary ? 1 : 0,
        'date': date,
        'deleted': deleted ? 1 : 0,
        'updated_at': updatedAt,
      };

  factory TimeSlot.fromMap(Map<String, dynamic> m) => TimeSlot(
        id: m['id'],
        weekday: m['weekday'],
        startTime: m['start_time'],
        endTime: m['end_time'],
        name: m['name'],
        temporary: (m['temporary'] ?? 0) == 1,
        date: m['date'],
        deleted: (m['deleted'] ?? 0) == 1,
        updatedAt: m['updated_at'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'weekday': weekday,
        'start_time': startTime,
        'end_time': endTime,
        'name': name,
        'temporary': temporary,
        'date': date,
        'deleted': deleted,
        'updated_at': updatedAt,
      };

  factory TimeSlot.fromJson(Map<String, dynamic> m) => TimeSlot(
        id: m['id'],
        weekday: m['weekday'],
        startTime: m['start_time'],
        endTime: m['end_time'],
        name: m['name'],
        temporary: m['temporary'] ?? false,
        date: m['date'],
        deleted: m['deleted'] ?? false,
        updatedAt: m['updated_at'] ?? 0,
      );
}
