import 'package:flutter/material.dart';

import '../state/fee_store.dart';
import 'create_page.dart';
import 'manage_page.dart';
import 'settings_page.dart';
import 'status_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});

  final FeeStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final _controller = PageController();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The due date may have been crossed while the app was in the background.
    if (state == AppLifecycleState.resumed) widget.store.refreshIfNewDay();
  }

  void _select(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    _controller.animateToPage(i, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: PageView(
          controller: _controller,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            CreatePage(store: store),
            ManagePage(store: store),
            StatusPage(store: store, active: _index == 2),
            SettingsPage(store: store),
          ],
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final pending = store.unpaid.length;
            return NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.person_add_alt_1_outlined),
                  selectedIcon: Icon(Icons.person_add_alt_1),
                  label: 'Create',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.manage_accounts_outlined),
                  selectedIcon: Icon(Icons.manage_accounts),
                  label: 'Manage',
                ),
                NavigationDestination(
                  icon: Badge(
                    label: Text('$pending'),
                    isLabelVisible: pending > 0,
                    child: const Icon(Icons.fact_check_outlined),
                  ),
                  selectedIcon: Badge(
                    label: Text('$pending'),
                    isLabelVisible: pending > 0,
                    child: const Icon(Icons.fact_check),
                  ),
                  label: 'Status',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
