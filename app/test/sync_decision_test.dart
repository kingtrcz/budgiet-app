import 'package:budgiet/infrastructure/database/sync_decision.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SyncDecision decide(
    String local,
    String? cloud,
    String? baseline, {
    bool pristine = false,
    bool restorePending = false,
  }) => decideSnapshotSync(
    local: local,
    cloud: cloud,
    baseline: baseline,
    restorePending: restorePending,
    isPristine: () => pristine,
  );

  test(
    'First sync preserves existing data and lets pristine devices download',
    () {
      expect(
        decide('seed', 'remote', null, pristine: true),
        SyncDecision.download,
      );
      expect(decide('local', 'remote', null), SyncDecision.conflict);
      expect(decide('local', null, null), SyncDecision.upload);
    },
  );

  test('One-sided changes sync and competing changes conflict', () {
    expect(decide('base', 'remote', 'base'), SyncDecision.download);
    expect(decide('local', 'base', 'base'), SyncDecision.upload);
    expect(decide('local', 'remote', 'base'), SyncDecision.conflict);
    expect(decide('base', null, 'base'), SyncDecision.conflict);
  });

  test('Lost acknowledgement converges and a pending restore stays local', () {
    expect(decide('local', 'local', 'base'), SyncDecision.acknowledge);
    expect(
      decide('restored', 'restored', 'base', restorePending: true),
      SyncDecision.acknowledge,
    );
    expect(
      decide('restored', 'base', 'base', restorePending: true),
      SyncDecision.upload,
    );
    expect(
      decide('base', 'remote', 'base', restorePending: true),
      SyncDecision.conflict,
    );
  });

  test('Snapshot upload limit counts UTF-8 bytes at the boundary', () {
    final exact = 'á' * (snapshotUploadLimit ~/ 2);
    expect(canUploadSnapshot(exact.substring(1)), isTrue);
    expect(canUploadSnapshot(exact), isTrue);
    expect(canUploadSnapshot('${exact}x'), isFalse);
  });
}
