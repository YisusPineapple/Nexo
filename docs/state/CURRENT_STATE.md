# Current state

## Baseline anchors

- `origin/main` anchor: `9a1f503` (PR #3 `fix/slice-b-queue-end` merged, after `9202eb0` PR #2 and `8f0bb87` PR #1), version `0.0.12-beta+114`.
- Active Task 0.2 branch: `fix/task-02-restore-safety` (branched from `9a1f503`, pending PR merge to `main`).
- Toolchain pinned in `9669e61`: Flutter 3.44.7 / Dart 3.12.2 (`archive 3.6.1`, `drift 2.34.3`, `sqlite3 3.5.0`). Drift `schemaVersion = 17`.
- Local verification on `fix/task-02-restore-safety`: `flutter analyze` clean (0 issues); `flutter test` **309 passed + 1 skipped** (283 at `9a1f503` + 26 Task 0.2 tests).
- Physical Android verification on TECNO KJ5 (`android-arm64`, Android 13 API 33, `--profile`): export inside SAF subfolder, invalid ZIP rejection (`banner.webp`), valid DB-only restore + restart, and `nexo_task02.mp4` 30s screencast captured.

## Task 0.1 — complete

- Implemented: release signing validation before APK/AAB/universal APK; quality gates in `.github/workflows/build.yml`; least-privilege permissions; keytool password/alias validation; cleanup after artifact publication. No debug-signing release fallback.
- Verified locally and via GitHub Actions Run #99 (commit `375b30e`), and unified workflow/build numbering landed in `8f0bb87` (PR #1, removing `.github/workflows/release.yml` and adding `docs/CI_BUILD_NUMBERING.md`).
- Real remote GitHub Release publication remains unverified. CI artifacts are not a hosted release claim.

## Maintenance pending

- Node.js 20/24 warnings; setup-java v4→v5; ubuntu-latest→Ubuntu 26.

## Hotfix phase — closed

- `+102`: broken relative imports in for_you_screen.dart.
- `+103`: duplicate Hero tag crash (np_ prefix).
- `+104`: Result contract in PlaybackRepositoryImpl, with regression tests.
- Verification gap: `+103` is a UI change with no recorded screencast. Not reopened, but not claimed device-verified.
- No schema/migration changes in the hotfix phase.

## Version reconciliation — closed

| Commit | Version | Note |
|---|---|---|
| `9a1e734` | +105 | State doc claimed +104; text was stale at write time. Docs commit did increment. |
| `1520afc` | +106 | B2 |
| `ddce8bc` | +107 | B3 |
| `c2422f5` | +109 | +108 never committed (phantom working-tree build). |
| `fa92796` | +110 | B4 part 2 |
| `2744227` | +111 | T2.1 closure |
| `9669e61` | +112 | Flutter pin |
| `038c8b4` | +113 | Queue-end fix (F1/F7) |
| `bfbf42d` | +114 | Documentation reconciliation |
| `8f0bb87` | +114 | PR #1: CI build numbering unification (`release.yml` removed) |
| `9202eb0` | +114 | PR #2: scan-timing profiling & Vorbis-only ReplayGain gate (`7a851f7`) |
| `9a1f503` | +114 | PR #3: Slice B closure (`3f4881a` + `e754989`) |

- §9 strict monotonic increase satisfied across all commits (`pubspec.yaml` `+114` stays unchanged as local-build fallback per `AGENTS.md` §9).

## Slice B — closed (`9a1f503`)

- `ADR-001` ratified (`§10.1`, `§10.2`, `§10.3`, `§10.4`, `§10.7`), `B1` symmetry tests closed, `B2` closed, `B3` formally accepted with documented pre-`ddce8bc` test limitation, `Fix 5` (Option 5A) implemented + 4 tests, `syncQueue(-1)` & `F2` & `dispose()` fixed via `NexoAudioPlayerPort`, `[VERIFICAR]` removed with evidence, and physical TECNO KJ5 verification passed (30s screencast waived by owner, analogous to `+103`).

## Task 0.2 — Restore Safety (`fix/task-02-restore-safety`) — closed (pending PR merge)

- **Honest contract & UI (`BackupRepository`, `BackupParams`, `BackupController`, `SettingsScreen`):**
  - Removed misleading `includeLibrary` / `includePlaylists` / `includeSettings` flags; backup always snapshots `nexo.sqlite` (full local database) with optional `includeCovers` (default `false`, UI warns about size).
  - `BackupController` now returns `Result` (propagating `Failure.message` on `createBackup` and `BackupRestoreFailure.requiresRestart` on `restoreBackup`).
  - `SettingsScreen` displays real error messages and forces an exit/restart dialog if Phase 2 rollback occurred after `_db.close()`.
- **Consistent SQLite backup (`BackupRepositoryImpl.createBackup`):**
  - Uses `VACUUM INTO` into a private `temp_backup` directory (cleaned in `finally`, never placed in user `destinationDirectory`).
  - Awaits all async `ZipFileEncoder` operations (`addFile`, `addDirectory`-free regular-file iteration with `followLinks: false`, `close`) inside an `async` `Isolate.run` closure; rejects missing `nexo.sqlite`.
- **Safe streaming ZIP restore & two-phase rollback (`BackupRepositoryImpl.restoreBackup`):**
  - Replaced `archive 3.6.1`'s `extractFileToDisk()` (which swallowed `writeContent` exceptions, lacked real byte limits, and allowed symlinks) with manual `ZipDecoder().decodeBuffer(InputFileStream(...))` + `_CountingOutputStream` (`64 KB` buffer) enforcing strict allowlist (`nexo.sqlite` + `covers/<filename>`), rejecting symlinks, path traversal, duplicate DB entries, corrupt deflate streams, entry-count ceiling (`50,000`), and decompressed byte limits (`512 MB` / entry, `2 GB` total).
  - Phase 1 validates `PRAGMA integrity_check == 'ok'`, `0 < PRAGMA user_version <= _db.schemaVersion`, and required schema tables on the staged SQLite file, and stages the `covers/` swap (with rollback backup) **before** calling `await _db.close()`.
  - Phase 2 stops playback (`PlaybackController.stop()`) and cooperatively cancels active `SongRepositoryImpl` background loops across instances (`cancelBackgroundWork()`), closes `_db`, deletes residual `-wal`/`-shm` files, commits `nexo.sqlite`, resets `cover_cache.v17.purged` / `metadata_recovery.t9.done` when restoring `user_version < 17`, and rolls back both `nexo.sqlite` and `covers/` on disk if commit fails (`BackupRestoreFailure(requiresRestart: true)`).
  - **Post-device-test regression fix (verified by DB unit tests, pending optional physical re-check):** When restoring a DB-only backup without `covers/`, `_clearMissingCoverPathsOnStagedDb()` clears `cover_art_path` (`NULL`, and `has_no_cover = 0` for `user_version >= 11`) on the staged DB so UI does not hit missing cover file paths and `Force Library Rescan` can repopulate them.
- **Automated coverage (`+26` tests, all passing):**
  - `test/domain/usecases/backup_usecases_test.dart` (4 tests).
  - `test/data/repositories/backup_repository_impl_test.dart` (19 tests: `VACUUM INTO` probe, WAL concurrent-reader snapshot, missing DB, invalid SQLite, `user_version > 17`, missing tables, `../` traversal, disallowed extra file, patched central-dir symlink, corrupt deflate stream, streaming ZIP-bomb byte limit, DB-only cover-path clear + cover-included preservation, residual `-wal`/`-shm` cleanup, `user_version < 17` marker reset & Drift migration, and Phase 2 rollback).
  - `test/presentation/providers/backup_providers_test.dart` (2 tests: error propagation, playback stop + `cancelBackgroundWork` + `requiresRestart` forwarding).
  - `test/data/repositories/song_repository_impl_test.dart` (+1 test: cross-instance `cancelBackgroundWork()` aborting active cover extraction).
  - Note: `backup_repository_impl_test.dart` emits benign Drift multiple-`AppDatabase` debug warnings when `buildValidSqliteFile` opens a distinct temporary file while the test's `db` is open (same benign pattern as T2.1).
- **Physical Android verification (TECNO KJ5, Android 13, `--profile`):**
  - Export backup (`includeCovers: false`) into SAF subfolder under `Download/` (Android 11+ SAF restricts `Download/` root directly) succeeded cleanly.
  - Invalid ZIP (`banner.webp` entry) rejected cleanly (`ValidationFailure`), preserving live library.
  - Valid DB-only restore + exit/restart removed post-backup test playlist and preserved library/preferences; surfaced the dangling `cover_art_path` UX issue subsequently fixed and covered by unit tests above.
  - 30-second screencast captured (`nexo_task02.mp4`, 11.1 MB) for PR attachment (untracked, not committed).

## Test-count reconciliation

- `038c8b4`: 258 passed + 1 skipped.
- `9202eb0` (`7a851f7`): 260 passed + 1 skipped.
- `9a1f503` (Slice B): 283 passed + 1 skipped.
- `fix/task-02-restore-safety`: +4 (`backup_usecases_test.dart`), +19 (`backup_repository_impl_test.dart`), +2 (`backup_providers_test.dart`), +1 (`song_repository_impl_test.dart`) = **309 passed + 1 skipped** (`song_repository_pagination_benchmark_test.dart` under `@Skip`).