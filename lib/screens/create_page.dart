import 'package:flutter/material.dart';

import '../state/fee_store.dart';
import '../widgets/common.dart';
import '../widgets/student_form.dart';

class CreatePage extends StatefulWidget {
  const CreatePage({super.key, required this.store});

  final FeeStore store;

  @override
  State<CreatePage> createState() => _CreatePageState();
}

class _CreatePageState extends State<CreatePage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final store = widget.store;
    final settings = store.settings;
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(
              title: 'Create',
              subtitle: 'Register a student and set the next fee due date.',
            ),
            ListenableBuilder(
              listenable: settings,
              builder: (context, _) => StudentForm(
                currency: settings.currency,
                submitLabel: 'Save Student',
                submitIcon: Icons.save_rounded,
                resetOnSuccess: true,
                onSubmit: (name, className, fee, due) async {
                  await store.add(name: name, className: className, fee: fee, due: due);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text('$name saved to the database')));
                },
              ),
            ),
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: store,
              builder: (context, _) => Text(
                store.isPublicStorage
                    ? 'Records are saved automatically in Documents/FeesRegistration.'
                    : 'Records are saved in private app storage. Move them to Documents from Settings.',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
