import 'package:flutter/material.dart';

import 'data/app_database.dart';
import 'data/storage_access.dart';
import 'screens/home_shell.dart';
import 'screens/storage_setup_page.dart';
import 'state/fee_store.dart';
import 'state/settings_store.dart';

enum _Phase { loading, askStorage, ready, failed }

class FeesApp extends StatefulWidget {
  const FeesApp({super.key});

  @override
  State<FeesApp> createState() => _FeesAppState();
}

class _FeesAppState extends State<FeesApp> {
  final _settings = SettingsStore();
  final _db = AppDatabase();
  FeeStore? _store;
  _Phase _phase = _Phase.loading;
  String? _message;

  @override
  void initState() {
    super.initState();
    _run(_boot);
  }

  @override
  void dispose() {
    _store?.dispose();
    _db.close();
    _settings.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _message = '$e';
        _phase = _Phase.failed;
      });
    }
  }

  Future<void> _boot() async {
    await _settings.load();
    final granted = await StorageAccess.has();
    if (granted || _settings.useAppStorage) {
      await _start(publicStorage: granted && !_settings.useAppStorage);
    } else if (mounted) {
      setState(() => _phase = _Phase.askStorage);
    }
  }

  Future<void> _start({required bool publicStorage}) async {
    try {
      await _db.open(publicStorage: publicStorage);
    } catch (_) {
      if (!publicStorage) rethrow;
      await _db.open(publicStorage: false);
    }
    final store = FeeStore(_db, _settings);
    await store.load();
    if (!mounted) {
      store.dispose();
      return;
    }
    setState(() {
      _store = store;
      _phase = _Phase.ready;
    });
  }

  Future<void> _allow() async {
    final ok = await StorageAccess.request();
    if (!mounted) return;
    if (ok) {
      await _settings.setUseAppStorage(false);
      await _start(publicStorage: true);
    } else {
      setState(() => _message =
          'Access was not granted. Allow it to keep your data in Documents, or continue with private app storage.');
    }
  }

  Future<void> _skip() async {
    await _settings.setUseAppStorage(true);
    await _start(publicStorage: false);
  }

  ThemeData _theme(Brightness brightness) => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4F46E5), brightness: brightness),
      );

  Widget _screen() {
    switch (_phase) {
      case _Phase.loading:
        return const _Splash(key: ValueKey('splash'));
      case _Phase.askStorage:
        return StorageSetupPage(
          key: const ValueKey('storage'),
          message: _message,
          onAllow: () => _run(_allow),
          onSkip: () => _run(_skip),
        );
      case _Phase.ready:
        return HomeShell(key: const ValueKey('home'), store: _store!);
      case _Phase.failed:
        return _Failure(
          key: const ValueKey('failed'),
          message: _message ?? 'Unknown error',
          onRetry: () {
            setState(() => _phase = _Phase.loading);
            _run(_boot);
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) => MaterialApp(
        title: 'Fee Register',
        debugShowCheckedModeBanner: false,
        themeMode: _settings.themeMode,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: AnimatedSwitcher(duration: const Duration(milliseconds: 400), child: _screen()),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.85, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, v, child) => Transform.scale(scale: v, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.account_balance_wallet_rounded, size: 72, color: cs.primary),
              const SizedBox(height: 16),
              Text('Fee Register', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 24),
              const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 56, color: cs.error),
              const SizedBox(height: 16),
              Text('Something went wrong', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      ),
    );
  }
}
