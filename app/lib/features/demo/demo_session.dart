import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/app_theme.dart';
import '../../infrastructure/database/app_database.dart';
import '../accounts/presentation/providers/account_providers.dart';
import 'demo_data.dart';

class DemoSession extends StatefulWidget {
  const DemoSession({super.key, required this.onExit, required this.onReset});

  final VoidCallback onExit;
  final VoidCallback onReset;

  @override
  State<DemoSession> createState() => _DemoSessionState();
}

class _DemoSessionState extends State<DemoSession> {
  late final db = AppDatabase.forTesting(NativeDatabase.memory());
  late final Future<void> ready;
  late final ProviderContainer container;

  @override
  void initState() {
    super.initState();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        demoControlsProvider.overrideWithValue((
          exit: widget.onExit,
          reset: widget.onReset,
        )),
      ],
    );
    ready = seedDemoData(db, DateTime.now());
  }

  @override
  void dispose() {
    container.dispose();
    unawaited(
      ready
          .then<void>((_) {}, onError: (Object _, StackTrace _) {})
          .whenComplete(db.close),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: ready,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          !snapshot.hasError) {
        return UncontrolledProviderScope(
          container: container,
          child: const BudgietApp(),
        );
      }
      return MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          appBar: AppBar(title: const Text('Budgiet · Bemutató')),
          body: Center(
            child: snapshot.hasError
                ? TextButton(
                    onPressed: widget.onExit,
                    child: const Text('A bemutató nem indult el. Visszalépés'),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}
