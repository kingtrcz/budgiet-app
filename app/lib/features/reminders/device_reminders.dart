import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleListener;
import 'package:timezone/timezone.dart' as tz;

import '../../infrastructure/database/app_database.dart';
import '../accounts/presentation/providers/account_providers.dart';
import '../planning/data/planning_repository.dart';
import 'reminder_schedule.dart';

final deviceRemindersProvider = Provider<DeviceReminders?>((ref) {
  if (!DeviceReminders.supported || ref.watch(sessionUidProvider) == null) {
    return null;
  }
  final reminders = DeviceReminders(ref.watch(databaseProvider));
  ref.onDispose(reminders.dispose);
  return reminders;
});

class DeviceReminders {
  DeviceReminders(this.db) {
    _changes = db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            db.userSettings,
            db.recurringRules,
            db.recurringOccurrences,
            db.recurringPayments,
            db.transactions,
            db.savingsGoals,
            db.goalAllocations,
          },
        )
        .watch()
        .listen((_) => refresh(), onError: (Object _) {});
    _lifecycle = AppLifecycleListener(onResume: refresh);
  }

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void> _queue = Future.value();
  static bool _initialized = false;

  final AppDatabase db;
  late final StreamSubscription<Object?> _changes;
  late final AppLifecycleListener _lifecycle;
  Timer? _debounce;
  bool _disposed = false;
  Map<int, DateTime>? _scheduled;

  static Future<void> _initialize() async {
    if (!_initialized) {
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('ic_budgiet_reminder'),
        ),
      );
      _initialized = true;
    }
  }

  Future<bool> enable() async {
    await _initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() == true;
  }

  void refresh() {
    if (_disposed) {
      return;
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _queue = _queue
          .then((_) async {
            if (!_disposed) {
              await _reconcile();
            }
          })
          .catchError((Object _) {
            _scheduled = null;
          });
    });
  }

  Future<void> _reconcile() async {
    final now = DateTime.now();
    final settings = {
      for (final setting in await db.select(db.userSettings).get())
        setting.key: setting.value,
    };
    final desired = <int, DateTime>{};
    if (settings[deviceRemindersKey] == 'on' && settings['alerts'] != 'off') {
      final lead = switch (settings['reminderLeadDays']) {
        '1' => 1,
        '3' => 3,
        _ => 7,
      };
      final planning = PlanningRepository(db);
      final days = <DateTime>{};
      if (settings['reminderPayments'] != 'off') {
        await planning.generate(DateTime(now.year, now.month, now.day + 30));
        final activeExpenses = {
          for (final rule in await db.select(db.recurringRules).get())
            if (rule.active && rule.type == 'expense') rule.id,
        };
        final limit = PlanningRepository.day(
          DateTime(now.year, now.month, now.day + 30),
        );
        for (final entry in await db.select(db.recurringOccurrences).get()) {
          if (!activeExpenses.contains(entry.ruleId) ||
              entry.dueDate.compareTo(limit) > 0) {
            continue;
          }
          final due = DateTime.parse(entry.dueDate);
          final time = reminderTime(due, lead, now);
          if (time != null &&
              !await planning.isSkipped(entry.id) &&
              await planning.paid(entry.id) < entry.amountMinor) {
            days.add(time);
          }
        }
      }
      if (settings['reminderGoals'] == 'on') {
        final allocations = await db.select(db.goalAllocations).get();
        final exchanges = await planning.goalExchanges();
        for (final goal in await db.select(db.savingsGoals).get()) {
          final due = DateTime.parse(goal.deadline);
          final time = reminderTime(due, lead, now);
          if (time == null ||
              time.isAfter(now.add(const Duration(days: 30))) ||
              await planning.isGoalClosed(goal.id)) {
            continue;
          }
          final saved = allocations
              .where((entry) => entry.goalId == goal.id)
              .fold<int>(
                0,
                (sum, entry) =>
                    sum +
                    (exchanges[entry.id]?.targetMinor ?? entry.amountMinor),
              );
          if (saved < goal.targetMinor) {
            days.add(time);
          }
        }
      }
      for (final time in days.toList()..sort()) {
        desired[time.year * 10000 + time.month * 100 + time.day] = time;
      }
    }
    if (_disposed || mapEquals(_scheduled, desired)) {
      return;
    }
    await _initialize();
    await _plugin.cancelAll();
    for (final entry in desired.entries) {
      if (_disposed) {
        return;
      }
      await _plugin.zonedSchedule(
        entry.key,
        'Budgiet-emlékeztető',
        'Hamarosan fizetési vagy megtakarítási határidőd lesz.',
        tz.TZDateTime.from(entry.value, tz.UTC),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'budgiet_reminders',
            'Pénzügyi emlékeztetők',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    _scheduled = desired;
  }

  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _lifecycle.dispose();
    unawaited(_changes.cancel());
    _queue = _queue
        .then((_) async {
          if (_initialized) {
            await _plugin.cancelAll();
          }
        })
        .catchError((Object _) {});
  }
}
