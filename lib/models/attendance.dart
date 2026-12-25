class Attendance {
  final String id; // uuid
  final String slotId;
  final String date; // YYYY-MM-DD
  final String studentId;
  final bool present;
  final bool deleted;
  final int updatedAt;

  Attendance({
    required this.id,
    required this.slotId,
    required this.date,
    required this.studentId,
    required this.present,
    this.deleted = false,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'slot_id': slotId,
        'date': date,
        'student_id': studentId,
        'present': present ? 1 : 0,
        'deleted': deleted ? 1 : 0,
        'updated_at': updatedAt,
      };

  factory Attendance.fromMap(Map<String, dynamic> m) => Attendance(
        id: m['id'],
        slotId: m['slot_id'],
        date: m['date'],
        studentId: m['student_id'],
        present: (m['present'] ?? 0) == 1,
        deleted: (m['deleted'] ?? 0) == 1,
        updatedAt: m['updated_at'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'slot_id': slotId,
        'date': date,
        'student_id': studentId,
        'present': present,
        'deleted': deleted,
        'updated_at': updatedAt,
      };

  factory Attendance.fromJson(Map<String, dynamic> m) => Attendance(
        id: m['id'],
        slotId: m['slot_id'],
        date: m['date'],
        studentId: m['student_id'],
        present: m['present'] ?? false,
        deleted: m['deleted'] ?? false,
        updatedAt: m['updated_at'] ?? 0,
      );
}
