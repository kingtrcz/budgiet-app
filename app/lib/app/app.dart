import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/reminders/device_reminders.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class BudgietApp extends ConsumerWidget {
  const BudgietApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(deviceRemindersProvider);
    return MaterialApp.router(
      title: 'Budgiet',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
