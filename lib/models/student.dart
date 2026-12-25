class Student {
  final String id; // uuid
  final String name;
  final String joinDate; // YYYY-MM-DD
  final bool deleted;
  final int updatedAt; // 毫秒时间戳

  Student({
    required this.id,
    required this.name,
    required this.joinDate,
    this.deleted = false,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'join_date': joinDate,
        'deleted': deleted ? 1 : 0,
        'updated_at': updatedAt,
      };

  factory Student.fromMap(Map<String, dynamic> m) => Student(
        id: m['id'],
        name: m['name'],
        joinDate: m['join_date'],
        deleted: (m['deleted'] ?? 0) == 1,
        updatedAt: m['updated_at'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'join_date': joinDate,
        'deleted': deleted,
        'updated_at': updatedAt,
      };

  factory Student.fromJson(Map<String, dynamic> m) => Student(
        id: m['id'],
        name: m['name'],
        joinDate: m['join_date'],
        deleted: m['deleted'] ?? false,
        updatedAt: m['updated_at'] ?? 0,
      );
}
