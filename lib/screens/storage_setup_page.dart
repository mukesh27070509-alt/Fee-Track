import 'package:flutter/material.dart';

import '../widgets/motion.dart';

class StorageSetupPage extends StatefulWidget {
  const StorageSetupPage({super.key, required this.onAllow, required this.onSkip, this.message});

  final Future<void> Function() onAllow;
  final Future<void> Function() onSkip;
  final String? message;

  @override
  State<StorageSetupPage> createState() => _StorageSetupPageState();
}

class _StorageSetupPageState extends State<StorageSetupPage> {
  bool _busy = false;

  Future<void> _go(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    await job();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Entrance(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
                      child: Icon(Icons.folder_open_rounded, size: 48, color: cs.onPrimaryContainer),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Keep your records in Documents',
                    textAlign: TextAlign.center,
                    style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Fee Register stores its database in Documents/FeesRegistration on your phone. '
                    'It is easy to back up and survives re-installing the app. '
                    'Android needs your permission ("All files access") to allow this.',
                    textAlign: TextAlign.center,
                    style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  if (widget.message != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.errorContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(widget.message!, style: TextStyle(color: cs.onErrorContainer)),
                    ),
                  ],
                  const SizedBox(height: 28),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    onPressed: _busy ? null : () => _go(widget.onAllow),
                    child: const Text('Allow access'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy ? null : () => _go(widget.onSkip),
                    child: const Text('Use private app storage instead'),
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
