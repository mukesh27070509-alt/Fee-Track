import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/student.dart';
import '../state/fee_store.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/student_form.dart';

class ManagePage extends StatefulWidget {
  const ManagePage({super.key, required this.store});

  final FeeStore store;

  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> with AutomaticKeepAliveClientMixin {
  final _search = TextEditingController();
  final _seen = <int>{};
  String _query = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<bool> _confirmDelete(Student s) async {
    final cs = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${s.name}?'),
        content: const Text('This removes the student and their fee record from the database. It cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _edit(Student s) {
    final store = widget.store;
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(sheet).bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Edit student',
                style: Theme.of(sheet).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              StudentForm(
                initial: s,
                currency: store.settings.currency,
                submitLabel: 'Update Student',
                submitIcon: Icons.check_rounded,
                onSubmit: (name, className, fee, due) async {
                  await store.save(s.copyWith(name: name, className: className, fee: fee, dueDate: dateOnly(due)));
                  messenger
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text('$name updated')));
                  if (sheet.mounted) Navigator.pop(sheet);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final store = widget.store;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: ListenableBuilder(
              listenable: store,
              builder: (context, _) {
                final n = store.all.length;
                return PageHeader(
                  title: 'Manage',
                  subtitle: '$n ${n == 1 ? 'student' : 'students'} · edit or delete records',
                  bottom: 12,
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search by name or class',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListenableBuilder(
              listenable: store,
              builder: (context, _) {
                final q = _query;
                final list = q.isEmpty
                    ? store.all
                    : store.all
                        .where((s) => s.name.toLowerCase().contains(q) || s.className.toLowerCase().contains(q))
                        .toList();
                _seen.retainAll(list.map((s) => s.id!));
                if (store.all.isEmpty) {
                  return const EmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'No students yet',
                    message: 'Add a student from the Create tab and they will show up here.',
                  );
                }
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No matches',
                    message: 'Try a different name or class.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final s = list[i];
                    final fresh = _seen.add(s.id!);
                    return Entrance(
                      key: ValueKey(s.id),
                      animate: fresh,
                      delay: Duration(milliseconds: 40 * math.min(i, 8)),
                      child: _ManageCard(
                        student: s,
                        currency: store.settings.currency,
                        today: store.today,
                        onEdit: () => _edit(s),
                        confirm: () => _confirmDelete(s),
                        onDelete: () => store.remove(s.id!),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ManageCard extends StatefulWidget {
  const _ManageCard({
    required this.student,
    required this.currency,
    required this.today,
    required this.onEdit,
    required this.confirm,
    required this.onDelete,
  });

  final Student student;
  final String currency;
  final DateTime today;
  final VoidCallback onEdit;
  final Future<bool> Function() confirm;
  final Future<void> Function() onDelete;

  @override
  State<_ManageCard> createState() => _ManageCardState();
}

class _ManageCardState extends State<_ManageCard> {
  final _exit = GlobalKey<ExitableState>();

  Future<void> _delete() async {
    if (!await widget.confirm()) return;
    await _exit.currentState?.exit();
    if (!mounted) return;
    try {
      await widget.onDelete();
    } catch (_) {
      await _exit.currentState?.restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final paid = s.isPaid && !s.dueDate.isBefore(widget.today);
    final overdue = !paid && s.dueDate.isBefore(widget.today);
    final trimmed = s.name.trim();
    final initial = trimmed.isEmpty ? '?' : String.fromCharCode(trimmed.runes.first).toUpperCase();

    return Exitable(
      key: _exit,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          color: cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: cs.primaryContainer,
                  foregroundColor: cs.onPrimaryContainer,
                  child: Text(initial, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Class ${s.className}  ·  ${fmtMoney(s.fee, widget.currency)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          StatusChip(
                            label: paid ? 'Paid' : (overdue ? 'Overdue' : 'Unpaid'),
                            background: paid
                                ? cs.primaryContainer
                                : (overdue ? cs.errorContainer : cs.secondaryContainer),
                            foreground: paid
                                ? cs.onPrimaryContainer
                                : (overdue ? cs.onErrorContainer : cs.onSecondaryContainer),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Due ${fmtDate(s.dueDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(tooltip: 'Edit', onPressed: widget.onEdit, icon: const Icon(Icons.edit_outlined)),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: _delete,
                  icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
