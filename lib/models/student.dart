import '../utils/format.dart';

class Student {
  const Student({
    this.id,
    required this.name,
    required this.className,
    required this.fee,
    required this.dueDate,
    this.isPaid = false,
    this.paidOn,
  });

  final int? id;
  final String name;
  final String className;
  final double fee;
  final DateTime dueDate; // date only
  final bool isPaid;
  final DateTime? paidOn;

  Student copyWith({
    int? id,
    String? name,
    String? className,
    double? fee,
    DateTime? dueDate,
    bool? isPaid,
    DateTime? paidOn,
    bool clearPaidOn = false,
  }) =>
      Student(
        id: id ?? this.id,
        name: name ?? this.name,
        className: className ?? this.className,
        fee: fee ?? this.fee,
        dueDate: dueDate ?? this.dueDate,
        isPaid: isPaid ?? this.isPaid,
        paidOn: clearPaidOn ? null : (paidOn ?? this.paidOn),
      );

  Map<String, Object?> toMap({bool forInsert = false}) => {
        if (id != null) 'id': id,
        'name': name,
        'class_name': className,
        'fee_amount': fee,
        'due_date': isoDate(dueDate),
        'is_paid': isPaid ? 1 : 0,
        'paid_on': paidOn?.toIso8601String(),
        if (forInsert) 'created_at': DateTime.now().toIso8601String(),
      };

  factory Student.fromMap(Map<String, Object?> m) => Student(
        id: m['id'] as int,
        name: m['name'] as String,
        className: m['class_name'] as String,
        fee: (m['fee_amount'] as num).toDouble(),
        dueDate: parseIsoDate(m['due_date'] as String),
        isPaid: (m['is_paid'] as int) == 1,
        paidOn: m['paid_on'] == null ? null : DateTime.parse(m['paid_on'] as String),
      );
}
