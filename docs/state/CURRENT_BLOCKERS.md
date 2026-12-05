# Current blockers

## Resolved (through `fix/task-02-restore-safety`)

- Remote CI verification (Run #99) and unified build numbering (`8f0bb87`, PR #1).
- Version reconciliation (`+105` through `+114`).
- Drift T2.1 warning diagnosed as benign false positive (same pattern applies to `backup_repository_impl_test.dart`'s temporary fixture DBs).
- **Slice B (`9a1f503`):** `ADR-001`, `B1`, `B2`, `B3`, `Fix 5`, `B4 / H3` (`syncQueue(-1)`, `F2`, `dispose()`, `[VERIFICAR]`) closed.
- **Task 0.2 — Restore Safety (`fix/task-02-restore-safety`):**
  - Backup contract & UI simplified honestly (`includeCovers` optional, default `false`), error propagation restored.
  - Consistent `VACUUM INTO` snapshot + async `ZipFileEncoder` fixes.
  - Streaming ZIP extraction on `archive 3.6.1` with `_CountingOutputStream`, allowlist, and symlink/traversal/deflate-error rejection.
  - Pre-close SQLite validation (`integrity_check`, `user_version`, required tables), two-phase `covers/` swap, residual `-wal`/`-shm` cleanup, `user_version < 17` marker reset, Phase 2 rollback (`requiresRestart`), and cooperative background scan/cover cancellation.
  - Verified with `flutter analyze` (0 issues), `flutter test` (`309 passed + 1 skipped`), physical TECNO KJ5 validation, and 30s screencast (`nexo_task02.mp4`). Post-device-run `_clearMissingCoverPathsOnStagedDb()` follow-up verified via DB unit tests.

## Open blockers / decision gates

- **Task 0.2 PR merge:** Commit and merge `fix/task-02-restore-safety` to `main` on GitHub (attach `nexo_task02.mp4` screencast to the PR; do not commit `.mp4` or `.vscode/`).
- **Real remote GitHub Release publication:** Unverified.
- **T9 P0 formal smoke-test sign-off:** Metadata + 3,517/3,533 covers observed extracted in TECNO KJ5 `nexo_crash.log`; formal T9 smoke checklist & performance follow-up (`readAllMetadata` running inside `pasada=covers`) still open.

## Open items (not Phase 0 Task 0.2 blockers)

- **Codec/preload error (`UnrecognizedInputFormatException`):** Observed on TECNO KJ5 `adb logcat` (`AndroidXMedia3/1.4.1`); `syncQueue` fails valid tracks when `_inactivePlayer` preloading `nextIndex` hits an unreadable file (`"Failed to sync queue to OS."`). Tracked under `T7` / decode-error resilience.
- **N1:** Indexing error feedback regression — untouched; test + screencast required.

## Historical evidence note

- "259 tests passing" (2026-09-21) not reconcilable with historical static counts; preserve as annotation only. Current verified baseline on `fix/task-02-restore-safety` is **309 passed + 1 skipped**.

## Next planned work

- After merging Task 0.2 PR: address **T9 P0 formal sign-off / `readAllMetadata`-in-covers bottleneck**, **T7 preload error isolation (`syncQueue` / `UnrecognizedInputFormatException`)**, and **N1**.