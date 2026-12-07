import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/student.dart';
import '../state/fee_store.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';

class StatusPage extends StatefulWidget {
  const StatusPage({super.key, required this.store, required this.active});

  final FeeStore store;
  final bool active; // true while this option is the selected one

  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _seenUnpaid = <int>{};
  final _seenPaid = <int>{};

  @override
  bool get wantKeepAlive => true;

  @override
  void didUpdateWidget(StatusPage old) {
    super.didUpdateWidget(old);
    // Every time the option is selected, the Unpaid tab opens first.
    if (widget.active && !old.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tabs.index != 0) _tabs.index = 0;
      });
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _toggle(Student s, {required bool toPaid}) async {
    final store = widget.store;
    final messenger = ScaffoldMessenger.of(context);
    if (toPaid) {
      final r = await store.markPaid(s);
      final text = r.newDue == null
          ? '${s.name} marked as paid'
          : '${s.name} paid · next due ${fmtDate(r.newDue!)}';
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(text),
          action: SnackBarAction(label: 'UNDO', onPressed: () => store.restore(r.previous)),
        ));
    } else {
      await store.markUnpaid(s);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('${s.name} moved back to Unpaid'),
          action: SnackBarAction(label: 'UNDO', onPressed: () => store.restore(s)),
        ));
    }
  }

  Widget _list({required bool unpaid}) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = unpaid ? store.unpaid : store.paid;
        final seen = unpaid ? _seenUnpaid : _seenPaid;
        seen.retainAll(items.map((s) => s.id!));
        if (items.isEmpty) {
          return unpaid
              ? const EmptyState(
                  icon: Icons.task_alt_rounded,
                  title: 'All caught up',
                  message: 'No unpaid fees right now.',
                )
              : const EmptyState(
                  icon: Icons.hourglass_empty_rounded,
                  title: 'No payments yet',
                  message: 'Tick a student in the Unpaid tab and they will move here.',
                );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final s = items[i];
            final fresh = seen.add(s.id!);
            return _StatusTile(
              key: ValueKey(s.id),
              student: s,
              paid: !unpaid,
              currency: store.settings.currency,
              today: store.today,
              animateIn: fresh,
              delay: Duration(milliseconds: 40 * math.min(i, 8)),
              onToggle: (st) => _toggle(st, toPaid: unpaid),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final store = widget.store;
    final cs = Theme.of(context).colorScheme;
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
                final pending = store.unpaid.fold<double>(0, (a, s) => a + s.fee);
                return PageHeader(
                  title: 'Paid / Unpaid',
                  subtitle: store.unpaid.isEmpty
                      ? 'Everyone is up to date'
                      : '${store.unpaid.length} pending · ${fmtMoney(pending, store.settings.currency)} to collect',
                  bottom: 12,
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ListenableBuilder(
              listenable: store,
              builder: (context, _) => TabBar(
                controller: _tabs,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: cs.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                labelColor: cs.onSecondaryContainer,
                unselectedLabelColor: cs.onSurfaceVariant,
                splashBorderRadius: BorderRadius.circular(14),
                tabs: [
                  Tab(text: 'Unpaid (${store.unpaid.length})'),
                  Tab(text: 'Paid (${store.paid.length})'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [_list(unpaid: true), _list(unpaid: false)],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatefulWidget {
  const _StatusTile({
    super.key,
    required this.student,
    required this.paid,
    required this.currency,
    required this.today,
    required this.animateIn,
    required this.delay,
    required this.onToggle,
  });

  final Student student;
  final bool paid;
  final String currency;
  final DateTime today;
  final bool animateIn;
  final Duration delay;
  final Future<void> Function(Student) onToggle;

  @override
  State<_StatusTile> createState() => _StatusTileState();
}

class _StatusTileState extends State<_StatusTile> {
  final _exit = GlobalKey<ExitableState>();
  late bool _checked = widget.paid;
  bool _busy = false;

  Future<void> _toggle(bool? _) async {
    if (_busy) return;
    _busy = true;
    setState(() => _checked = !widget.paid); // tick animates first
    await Future<void>.delayed(const Duration(milliseconds: 220));
    await _exit.currentState?.exit(); // then the row slides out
    if (!mounted) return;
    try {
      await widget.onToggle(widget.student); // moves the student to the other tab
    } catch (_) {
      _busy = false;
      if (mounted) setState(() => _checked = widget.paid);
      await _exit.currentState?.restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final days = daysBetween(widget.today, s.dueDate);

    final Color dueColor;
    if (widget.paid) {
      dueColor = cs.primary;
    } else if (days < 0) {
      dueColor = cs.error;
    } else if (days <= 3) {
      dueColor = cs.tertiary;
    } else {
      dueColor = cs.onSurfaceVariant;
    }

    final String dueText;
    if (widget.paid) {
      final on = s.paidOn == null ? '' : 'Paid on ${fmtDate(s.paidOn!)} · ';
      dueText = '${on}Next due ${fmtDate(s.dueDate)}';
    } else {
      dueText = '${dueLabel(s.dueDate, widget.today)} · ${fmtDate(s.dueDate)}';
    }

    return Entrance(
      animate: widget.animateIn,
      delay: widget.delay,
      child: Exitable(
        key: _exit,
        toLeft: widget.paid,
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
              padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
              child: Row(
                children: [
                  Transform.scale(
                    scale: 1.15,
                    child: Checkbox(
                      value: _checked,
                      onChanged: _toggle,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                  const SizedBox(width: 4),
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
                          'Class ${s.className}',
                          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.event_outlined, size: 15, color: dueColor),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                dueText,
                                style: tt.bodySmall?.copyWith(color: dueColor, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    fmtMoney(s.fee, widget.currency),
                    style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
