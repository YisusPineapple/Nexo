# Next task

## Gate status

- Task 0.1 complete (Run #99; unified CI numbering landed in `8f0bb87`). Hotfix phase closed.
- Scan profiling landed in `9202eb0` (`origin/main`).
- **Slice B closed on `fix/slice-b-queue-end`:**
  - `ADR-001` ratified (`§10.1`, `§10.2`, `§10.3`, `§10.4`, `§10.7`, `B3` acceptance, `Fix 5` Option 5A).
  - `B1` symmetry `Err` tests, `Fix 5` + 4 unit tests, `syncQueue(-1)` (6 caller routes + engine), `F2` (crossfade `all -> one -> off` + `_completeCrossfade` guard), `F7` test, `dispose()` sub-cancel fix, and `[VERIFICAR]` cleanup all complete (`flutter analyze` clean; `283 passed + 1 skipped`).
  - Physical Android verification passed on TECNO KJ5 (`--profile`, Escenarios 1–4 + `logcat`).
  - 30s screencast explicitly waived by owner (visual recording gap recorded, analogous to `+103`).
- Operational handoff step: merge `fix/slice-b-queue-end` PR into `main` on GitHub and start **Phase 0 / Task 0.2 — Restore Safety** on a clean branch from `main`.
- Do not interpret CI success as a hosted release.

## Slice B status

- B1: closed (`getAllQueues`/`deleteQueue` symmetry tests added).
- B2: closed on evidence.
- B3: closed via `ADR-001` (with documented limitation).
- B4 / H3: closed on unit/handler evidence (`283 passed + 1 skipped`) and physical TECNO KJ5 verification (30s screencast waived by owner).

## Independent items (separate from Slice B and Task 0.2)

- **T7 / preload resilience:** Isolate `_inactivePlayer` preload failures in `NexoAudioHandler.syncQueue()` and verify per-platform decoder support (`UnrecognizedInputFormatException` observed on TECNO KJ5 `adb logcat`).
- **N1:** Restore indexing error feedback (regression test + screencast).
- **T9 / scan follow-up:** Formal T9 P0 sign-off and investigate why `amr.readAllMetadata` runs during `pasada=covers` (`840.7 s` cumulative CPU observed on TECNO KJ5).

## Active next task: Phase 0 / Task 0.2 — Restore Safety

1. Verify backup/restore hypotheses in execution with characterization/regression tests first (`test/data/repositories/backup_repository_impl_test.dart`, `test/domain/usecases/backup_usecases_test.dart`) — do not promote hypotheses without test evidence.
2. Address ZIP safety (streaming extraction on `archive 3.6.1` with allowlist, no symlinks, real decompressed byte limits without relying on `extractFileToDisk` and awaiting async `ZipFileEncoder` operations), consistent SQLite snapshots in WAL mode (benchmark `VACUUM INTO` / `sqlite_version()` on TECNO KJ5), two-phase restoration with rollback before `_db.close()`, `-wal`/`-shm` cleanup, `user_version` + marker reconciliation, and honest backup options.
3. Physical TECNO KJ5 verification + 30s screencast (committed for Task 0.2 per owner agreement).