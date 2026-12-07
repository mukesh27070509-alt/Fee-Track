import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/student.dart';
import '../utils/format.dart';
import 'motion.dart';

enum _Phase { idle, busy, done }

/// Shared by the Create page and the Edit sheet in Manage.
class StudentForm extends StatefulWidget {
  const StudentForm({
    super.key,
    this.initial,
    required this.currency,
    required this.submitLabel,
    required this.submitIcon,
    required this.onSubmit,
    this.resetOnSuccess = false,
  });

  final Student? initial;
  final String currency;
  final String submitLabel;
  final IconData submitIcon;
  final bool resetOnSuccess;
  final Future<void> Function(String name, String className, double fee, DateTime due) onSubmit;

  @override
  State<StudentForm> createState() => _StudentFormState();
}

class _StudentFormState extends State<StudentForm> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _dueKey = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _name;
  late final TextEditingController _class;
  late final TextEditingController _fee;
  late final TextEditingController _dueText;
  late final AnimationController _enter;
  DateTime? _due;
  _Phase _phase = _Phase.idle;

  @override
  void initState() {
    super.initState();
    final s = widget.initial;
    _name = TextEditingController(text: s?.name ?? '');
    _class = TextEditingController(text: s?.className ?? '');
    _fee = TextEditingController(text: s == null ? '' : plainNumber(s.fee));
    _due = s?.dueDate;
    _dueText = TextEditingController(text: s == null ? '' : fmtDate(s.dueDate));
    _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  }

  @override
  void dispose() {
    _name.dispose();
    _class.dispose();
    _fee.dispose();
    _dueText.dispose();
    _enter.dispose();
    super.dispose();
  }

  InputDecoration _dec(String label, IconData icon, {String? prefix}) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        prefixText: prefix,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      );

  String? Function(String?) _required(String message) =>
      (v) => (v == null || v.trim().isEmpty) ? message : null;

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: _due ?? dateOnly(DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Next due date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _due = dateOnly(picked);
      _dueText.text = fmtDate(picked);
    });
    _dueKey.currentState?.validate();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_phase != _Phase.idle || !_formKey.currentState!.validate()) return;
    setState(() => _phase = _Phase.busy);
    try {
      await widget.onSubmit(
        _name.text.trim(),
        _class.text.trim(),
        double.parse(_fee.text.trim()),
        _due!,
      );
      if (!mounted) return;
      setState(() => _phase = _Phase.done);
      if (widget.resetOnSuccess) {
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        if (!mounted) return;
        _name.clear();
        _class.clear();
        _fee.clear();
        _dueText.clear();
        setState(() {
          _due = null;
          _phase = _Phase.idle;
        });
      } else {
        setState(() => _phase = _Phase.idle);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _phase = _Phase.idle);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  Widget _button(ColorScheme cs) {
    final Widget child = switch (_phase) {
      _Phase.idle => Row(
          key: const ValueKey('idle'),
          mainAxisSize: MainAxisSize.min,
          children: [Icon(widget.submitIcon), const SizedBox(width: 10), Text(widget.submitLabel)],
        ),
      _Phase.busy => SizedBox(
          key: const ValueKey('busy'),
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.5, color: cs.onPrimary),
        ),
      _Phase.done => const Row(
          key: ValueKey('done'),
          mainAxisSize: MainAxisSize.min,
          children: [Icon(Icons.check_circle_rounded), SizedBox(width: 10), Text('Saved')],
        ),
    };
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: _submit,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget row(int i, Widget child) => Staggered(
          animation: _enter,
          index: i,
          child: Padding(padding: const EdgeInsets.only(bottom: 16), child: child),
        );

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row(
            0,
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: _dec('Student Name', Icons.person_outline_rounded),
              validator: _required('Enter the student name'),
            ),
          ),
          row(
            1,
            TextFormField(
              controller: _class,
              textInputAction: TextInputAction.next,
              decoration: _dec('Class', Icons.school_outlined),
              validator: _required('Enter the class'),
            ),
          ),
          row(
            2,
            TextFormField(
              controller: _fee,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: _dec('Fee Amount', Icons.payments_outlined, prefix: '${widget.currency} '),
              validator: (v) {
                final n = double.tryParse((v ?? '').trim());
                return (n == null || n <= 0) ? 'Enter a valid fee amount' : null;
              },
            ),
          ),
          row(
            3,
            TextFormField(
              key: _dueKey,
              controller: _dueText,
              readOnly: true,
              onTap: _pickDate,
              decoration: _dec('Next Due Date', Icons.event_rounded)
                  .copyWith(suffixIcon: const Icon(Icons.arrow_drop_down_rounded)),
              validator: (v) => _due == null ? 'Pick the next due date' : null,
            ),
          ),
          Staggered(animation: _enter, index: 4, child: _button(cs)),
        ],
      ),
    );
  }
}
