import 'branch.dart';

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    this.branch = Branch.hawari,
    required this.staffId,
    required this.staffName,
    required this.roleLabel,
    required this.clockIn,
    this.clockOut,
    required this.shiftLabel,
  });

  final String id;
  final Branch branch;
  final String staffId;
  final String staffName;
  final String roleLabel;
  final DateTime clockIn;
  final DateTime? clockOut;
  final String shiftLabel;

  bool get isOpen => clockOut == null;

  Duration get duration => (clockOut ?? DateTime.now()).difference(clockIn);

  AttendanceRecord copyWith({DateTime? clockOut}) => AttendanceRecord(
        id: id,
        branch: branch,
        staffId: staffId,
        staffName: staffName,
        roleLabel: roleLabel,
        clockIn: clockIn,
        clockOut: clockOut ?? this.clockOut,
        shiftLabel: shiftLabel,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'branch': branch.name,
        'staffId': staffId,
        'staffName': staffName,
        'roleLabel': roleLabel,
        'clockIn': clockIn.millisecondsSinceEpoch,
        'clockOut': clockOut?.millisecondsSinceEpoch,
        'shiftLabel': shiftLabel,
      };

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) => AttendanceRecord(
        id: map['id'] as String? ?? '',
        branch: BranchX.fromCode(map['branch'] as String?),
        staffId: map['staffId'] as String? ?? '',
        staffName: map['staffName'] as String? ?? '',
        roleLabel: map['roleLabel'] as String? ?? '',
        clockIn: DateTime.fromMillisecondsSinceEpoch(
          (map['clockIn'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        ),
        clockOut: map['clockOut'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['clockOut'] as int)
            : null,
        shiftLabel: map['shiftLabel'] as String? ?? 'مسائية',
      );
}
