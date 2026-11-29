import 'dart:convert';

import 'app_database.dart';

class GoalExchange {
  const GoalExchange({
    required this.source,
    required this.target,
    required this.rate,
    required this.inverse,
    required this.targetMinor,
    required this.lotId,
  });

  static const prefix = 'goalExchange:';
  final String source;
  final String target;
  final String rate;
  final bool inverse;
  final int targetMinor;
  final String lotId;

  GoalExchange release(int amount) => GoalExchange(
    source: source,
    target: target,
    rate: rate,
    inverse: inverse,
    targetMinor: -amount,
    lotId: lotId,
  );

  String encode() => jsonEncode({
    'source': source,
    'target': target,
    'rate': rate,
    'inverse': inverse,
    'targetMinor': targetMinor,
    'lotId': lotId,
  });

  static Map<String, GoalExchange> fromSettings(
    Iterable<UserSetting> settings,
  ) {
    return {
      for (final row in settings)
        if (row.key.startsWith(prefix))
          row.key.substring(prefix.length): decode(row.value),
    };
  }

  static GoalExchange decode(String value) {
    final data = jsonDecode(value) as Map<String, dynamic>;
    return GoalExchange(
      source: data['source'] as String,
      target: data['target'] as String,
      rate: data['rate'] as String,
      inverse: data['inverse'] as bool,
      targetMinor: data['targetMinor'] as int,
      lotId: data['lotId'] as String,
    );
  }
}
