# Next task

## Gate status

- Task 0.1 complete (Run #99; unified CI numbering landed in `8f0bb87`). Hotfix phase closed.
- Scan profiling landed in `9202eb0`.
- Slice B closed on `main` (`9a1f503`, PR #3).
- **Phase 0 / Task 0.2 — Restore Safety implemented and verified on `fix/task-02-restore-safety`:**
  - `flutter analyze` clean (0 issues); `flutter test` **309 passed + 1 skipped** (+26 Task 0.2 tests).
  - Physical TECNO KJ5 verification passed (export in SAF subfolder, invalid ZIP rejection, valid restore + restart) + 30s screencast captured (`nexo_task02.mp4`, attach to PR).
  - Post-device DB-only cover-path clear (`_clearMissingCoverPathsOnStagedDb`) verified via unit tests.
- Operational next step: commit `fix/task-02-restore-safety` (excluding `.vscode/` and `*.mp4`), push, attach `nexo_task02.mp4` to the PR, and merge to `main`.
- Do not interpret CI success as a hosted release.

## Next engineering priorities after Task 0.2 merge

1. **T9 P0 formal sign-off & scan bottleneck follow-up:** Close formal P0 smoke checklist on TECNO KJ5 and verify/fix why `amr.readAllMetadata` runs during `pasada=covers` (`840.7 s` cumulative CPU measured in TECNO KJ5 `nexo_crash.log`).
2. **T7 / preload error isolation (`UnrecognizedInputFormatException`):** Isolate `_inactivePlayer` preload errors in `NexoAudioHandler.syncQueue()` so an unreadable `nextIndex` file does not abort valid track playback with `"Failed to sync queue to OS."`, and complete the per-platform format decoding audit.
3. **N1:** Restore indexing error feedback (regression test + screencast).
4. **Release readiness check (when preparing a release tag):** Verify `v*` tag GitHub Release publication and run the `lib/arm64-v8a/*.so` 64-bit check (`AGENTS.md` §7).