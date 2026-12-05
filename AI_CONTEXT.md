# AI context

Project: Nexo

`origin/main` anchor: `9a1f503` (`0.0.12-beta+114`, Slice B PR #3 merged).
Active Task 0.2 branch: `fix/task-02-restore-safety` (ready for PR merge to `main`).
Toolchain: Flutter 3.44.7 / Dart 3.12.2 (`archive 3.6.1`, `drift 2.34.3`, `sqlite3 3.5.0`). Drift `schemaVersion = 17`.

Task 0.1 status: Complete (`8f0bb87`, Run #99).
Hotfix phase: closed (`+102`/`+103`/`+104`).
Slice B status: Closed on `main` (`9a1f503`, `ADR-001`, `B1`/`B2`/`B3`/`B4`/`Fix 5`/`F2`/`syncQueue(-1)`).

Task 0.2 — Restore Safety status (`fix/task-02-restore-safety`):
- Honest backup contract & UI (`includeCovers` optional, default `false`); error messages and `BackupRestoreFailure.requiresRestart` surfaced in `BackupController` / `SettingsScreen`.
- `createBackup`: `VACUUM INTO` snapshot in private temp dir; async `ZipFileEncoder` calls awaited inside `Isolate.run`.
- `restoreBackup`: custom streaming ZIP extraction on `archive 3.6.1` with `_CountingOutputStream` (strict allowlist, no symlinks/traversal, deflate error propagation, real byte/entry limits); pre-close SQLite validation (`integrity_check`, `user_version`, required tables); staging clear of dangling `cover_art_path` on DB-only restores; two-phase `covers/` swap before `_db.close()`; residual `-wal`/`-shm` cleanup; `user_version < 17` marker reset; Phase 2 rollback; cooperative cross-instance `SongRepository.cancelBackgroundWork()` + `PlaybackController.stop()`.
- Verified: `flutter analyze` clean (0 issues); `flutter test` **309 passed + 1 skipped**; physical TECNO KJ5 verification + 30s screencast (`nexo_task02.mp4`, attach to PR). Post-device `_clearMissingCoverPathsOnStagedDb()` fix verified in DB unit tests.

Remaining open items:
- `T9`: metadata/cover extraction verified working on TECNO KJ5 (`3,517/3,533` covers), formal P0 sign-off & `readAllMetadata`-during-covers follow-up open.
- `T7` / preload error: TECNO KJ5 `adb logcat` observed `ExoPlayer` `UnrecognizedInputFormatException` during `_inactivePlayer` preload in `syncQueue()`, blocking playback of valid adjacent AAC tracks with `"Failed to sync queue to OS."`.
- `N1`: indexing error feedback regression.
- Unverified: real remote GitHub Release publication (`v*` tag).

Next: commit/push `fix/task-02-restore-safety` (attach `nexo_task02.mp4` to PR, exclude `.vscode/` and `.mp4` from git), merge to `main`, then tackle `T9` P0 sign-off / `T7` preload isolation / `N1`.