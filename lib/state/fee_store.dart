import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../models/student.dart';
import '../utils/format.dart';
import 'settings_store.dart';

class PayResult {
  const PayResult(this.previous, this.newDue);
  final Student previous;
  final DateTime? newDue; // set when an overdue due date had to be moved forward
}

/// In-memory cache over the SQLite database. Widgets listen to this and only the
/// affected lists rebuild; the database is queried once per load.
class FeeStore extends ChangeNotifier {
  FeeStore(this._db, this.settings);

  final AppDatabase _db;
  final SettingsStore settings;

  List<Student> _all = [];
  List<Student> _unpaid = [];
  List<Student> _paid = [];
  DateTime _today = dateOnly(DateTime.now());
  Timer? _midnight;

  List<Student> get all => _all;
  List<Student> get unpaid => _unpaid;
  List<Student> get paid => _paid;
  DateTime get today => _today;
  String get storagePath => _db.path;
  bool get isPublicStorage => _db.isPublic;

  static int _byName(Student a, Student b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());

  static int _byDue(Student a, Student b) {
    final c = a.dueDate.compareTo(b.dueDate);
    return c != 0 ? c : _byName(a, b);
  }

  Future<void> load() async {
    _today = dateOnly(DateTime.now());
    await _db.expirePaid(_today);
    _all = await _db.all();
    _split();
    _scheduleMidnight();
    notifyListeners();
  }

  void refreshIfNewDay() {
    if (dateOnly(DateTime.now()) != _today) load();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1, 0, 0, 2);
    _midnight = Timer(next.difference(now), load);
  }

  void _split() {
    final u = <Student>[];
    final p = <Student>[];
    for (final s in _all) {
      (s.isPaid ? p : u).add(s);
    }
    u.sort(_byDue);
    p.sort(_byDue);
    _unpaid = u;
    _paid = p;
  }

  void _refresh() {
    _all.sort(_byName);
    _split();
    notifyListeners();
  }

  Future<void> add({
    required String name,
    required String className,
    required double fee,
    required DateTime due,
  }) async {
    final draft = Student(name: name, className: className, fee: fee, dueDate: dateOnly(due));
    final id = await _db.insert(draft);
    _all = [..._all, draft.copyWith(id: id)];
    _refresh();
  }

  Future<void> save(Student s) async {
    final fixed = s.isPaid && s.dueDate.isBefore(_today)
        ? s.copyWith(isPaid: false, clearPaidOn: true)
        : s;
    await _db.update(fixed);
    _all = [for (final x in _all) x.id == fixed.id ? fixed : x];
    _refresh();
  }

  Future<void> remove(int id) async {
    await _db.delete(id);
    _all = _all.where((s) => s.id != id).toList();
    _split();
    notifyListeners();
  }

  /// Marks a student as paid. If the due date has already passed it is moved
  /// forward by the billing cycle so the student doesn't bounce straight back.
  Future<PayResult> markPaid(Student s) async {
    var due = s.dueDate;
    DateTime? moved;
    if (due.isBefore(_today)) {
      final step = settings.cycleMonths;
      var k = 1;
      while (addMonths(s.dueDate, step * k).isBefore(_today)) {
        k++;
      }
      due = addMonths(s.dueDate, step * k);
      moved = due;
    }
    await save(s.copyWith(isPaid: true, paidOn: DateTime.now(), dueDate: due));
    return PayResult(s, moved);
  }

  Future<void> markUnpaid(Student s) => save(s.copyWith(isPaid: false, clearPaidOn: true));

  Future<void> restore(Student snapshot) => save(snapshot);

  Future<void> clearAll() async {
    await _db.deleteAll();
    _all = [];
    _split();
    notifyListeners();
  }

  Future<bool> moveToDocuments() async {
    final ok = await _db.switchToPublic();
    await load();
    return ok;
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }
}
