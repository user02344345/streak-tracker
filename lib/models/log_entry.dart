import 'package:cloud_firestore/cloud_firestore.dart';

enum LogType { tap, hours }

/// A single log entry. For [LogType.tap], one per goal+date (docId = date).
/// For [LogType.hours], many per day are allowed and they sum.
class LogEntry {
  final String id;

  /// The local-date the log is *attributed* to (YYYY-MM-DD in user TZ).
  final DateTime date;
  final DateTime createdAt;
  final LogType type;
  final int? durationMinutes;

  const LogEntry({
    required this.id,
    required this.date,
    required this.createdAt,
    required this.type,
    this.durationMinutes,
  });

  Map<String, dynamic> toJson() => {
        'date': _dateOnlyString(date),
        'createdAt': Timestamp.fromDate(createdAt),
        'type': type.name,
        if (durationMinutes != null) 'durationMinutes': durationMinutes,
      };

  factory LogEntry.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> snap) {
    final j = snap.data()!;
    return LogEntry(
      id: snap.id,
      date: _parseDate(j['date'] as String),
      createdAt: (j['createdAt'] as Timestamp).toDate(),
      type: LogType.values.byName(j['type'] as String),
      durationMinutes: j['durationMinutes'] as int?,
    );
  }
}

String _dateOnlyString(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _parseDate(String s) {
  final parts = s.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

/// Public helper so other layers (repository, sheets) can produce the same docId.
String dateOnlyString(DateTime d) => _dateOnlyString(d);
