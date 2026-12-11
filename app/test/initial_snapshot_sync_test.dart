import 'package:budgiet/infrastructure/database/app_database.dart';
import 'package:budgiet/infrastructure/database/cloud_sync.dart';
import 'package:budgiet/infrastructure/database/sync_decision.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('First sync detects a renamed default category', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final sync = CloudSync(db, 'user-a');
    addTearDown(sync.stop);

    final pristineSnapshot = await sync.snapshot();

    await db.customStatement('UPDATE categories SET name = ? WHERE id = ?', [
      'Groceries',
      'food',
    ]);
    final localSnapshot = await sync.snapshot();

    await db.customStatement('UPDATE categories SET name = ? WHERE id = ?', [
      'Food and drink',
      'food',
    ]);
    final cloudSnapshot = await sync.snapshot();

    SyncDecision decide(String local) => decideSnapshotSync(
      local: local,
      cloud: cloudSnapshot,
      baseline: null,
      restorePending: false,
      isPristine: () => CloudSync.isPristineSnapshot(local),
    );

    expect(await db.select(db.categories).get(), hasLength(6));
    expect(decide(pristineSnapshot), SyncDecision.download);
    expect(decide(localSnapshot), SyncDecision.conflict);
  });
}
