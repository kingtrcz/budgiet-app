import 'dart:convert';

enum SyncDecision { acknowledge, download, upload, conflict }

const snapshotUploadLimit = 750000;

bool canUploadSnapshot(String payload) =>
    utf8.encode(payload).length <= snapshotUploadLimit;

SyncDecision decideSnapshotSync({
  required String local,
  required String? cloud,
  required String? baseline,
  required bool restorePending,
  required bool Function() isPristine,
}) {
  if (cloud == local) {
    return SyncDecision.acknowledge;
  }
  if (cloud != null &&
      !restorePending &&
      (local == baseline || (baseline == null && isPristine()))) {
    return SyncDecision.download;
  }
  return cloud == baseline ? SyncDecision.upload : SyncDecision.conflict;
}
