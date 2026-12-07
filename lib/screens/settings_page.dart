import 'package:flutter/material.dart';

import '../state/fee_store.dart';
import '../widgets/common.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.store});

  final FeeStore store;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with AutomaticKeepAliveClientMixin {
  static const _currencies = ['₹', '\$', '€', '£'];
  static const _cycles = {1: 'Monthly', 3: 'Quarterly', 6: 'Half-yearly', 12: 'Yearly'};

  bool _moving = false;

  @override
  bool get wantKeepAlive => true;

  Future<void> _move() async {
    setState(() => _moving = true);
    final ok = await widget.store.moveToDocuments();
    if (ok) await widget.store.settings.setUseAppStorage(false);
    if (!mounted) return;
    setState(() => _moving = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(ok
            ? 'Database is now saved in the Documents folder'
            : 'Storage access was not granted'),
      ));
  }

  Future<void> _clear() async {
    final cs = Theme.of(context).colorScheme;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all students?'),
        content: const Text('Every student and fee record will be removed from the database. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.clearAll();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('All records deleted')));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final store = widget.store;
    final settings = store.settings;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([store, settings]),
        builder: (context, _) {
          final public = store.isPublicStorage;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const PageHeader(title: 'Settings', subtitle: 'Appearance, fees and storage'),
              _Section(
                title: 'Appearance',
                icon: Icons.palette_outlined,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_rounded), label: Text('System')),
                    ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_rounded), label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_rounded), label: Text('Dark')),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => settings.setThemeMode(s.first),
                ),
              ),
              _Section(
                title: 'Fees',
                icon: Icons.payments_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Currency symbol', style: tt.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final c in _currencies)
                          ChoiceChip(
                            label: Text(c),
                            selected: settings.currency == c,
                            onSelected: (_) => settings.setCurrency(c),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Billing cycle', style: tt.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final e in _cycles.entries)
                          ChoiceChip(
                            label: Text(e.value),
                            selected: settings.cycleMonths == e.key,
                            onSelected: (_) => settings.setCycle(e.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'When an overdue student is ticked as paid, the next due date moves forward by this cycle.',
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              _Section(
                title: 'Storage',
                icon: Icons.folder_open_rounded,
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            public ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                            color: public ? cs.primary : cs.tertiary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              public ? 'Saved in the Documents folder' : 'Saved in private app storage',
                              style: tt.titleSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        store.storagePath,
                        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                      if (!public) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Allow "All files access" to keep the database in Documents/FeesRegistration. '
                          'Your existing records are copied across.',
                          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          onPressed: _moving ? null : _move,
                          icon: _moving
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.lock_open_rounded),
                          label: const Text('Allow access & move to Documents'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              _Section(
                title: 'Data',
                icon: Icons.delete_sweep_outlined,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: cs.error,
                    side: BorderSide(color: cs.error.withValues(alpha: 0.5)),
                  ),
                  onPressed: store.all.isEmpty ? null : _clear,
                  icon: const Icon(Icons.delete_forever_rounded),
                  label: const Text('Delete all students'),
                ),
              ),
              _Section(
                title: 'About',
                icon: Icons.info_outline_rounded,
                child: Text(
                  'Fee Register 1.0.0\n${store.all.length} ${store.all.length == 1 ? 'student' : 'students'} stored',
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.child});

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: cs.primary),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
