# AI context

Project: Nexo

`origin/main` anchor: `9202eb0` (`0.0.12-beta+114`, includes PR #1 `8f0bb87` and PR #2 `7a851f7`).
Slice B branch: `fix/slice-b-queue-end` (pending PR merge to `main`).
Toolchain: Flutter 3.44.7 / Dart 3.12.2 (`archive 3.6.1`, `drift 2.34.3`, `sqlite3 3.5.0`). Drift `schemaVersion = 17`.

Task 0.1 status: Complete (Run #99; unified CI build numbering in `8f0bb87` removed `.github/workflows/release.yml` and added `docs/CI_BUILD_NUMBERING.md`).
Hotfix phase: closed (`+102`/`+103`/`+104`).

Slice B status (`fix/slice-b-queue-end` — closed):
- `ADR-001` (`docs/decisions/ADR_001_queue_end_audio_contract.md`): §10.1/§10.2/§10.3/§10.4/§10.7 ratified; B3 accepted with documented limitation; Fix 5 Option 5A selected.
- `B1` closed (`getAllQueues`/`deleteQueue` Err tests); `B2` closed; `B3` accepted; `Fix 5` implemented in `PlaybackQueueCallbacks` + 4 tests; `[VERIFICAR]` removed with evidence.
- `NexoAudioHandler`: minimal `NexoAudioPlayerPort` test seam (`NexoAudioHandler.forTest`, zero channel mocks); `syncQueue(-1)` & out-of-range keep `_isEnded = true` and stop non-idle players; active crossfade aborted on live `syncQueue` repeat/queue change; `_completeCrossfade()` no longer increments past queue bounds; `dispose()` cancels stream subscriptions before closing controllers.
- Verified: `flutter analyze` clean (0 issues); `flutter test` **283 passed + 1 skipped**.
- Physical Android verification (TECNO KJ5, Android 13, `--profile`): queue-end teardown, live crossfade `all -> one -> off`, cold-start `syncQueue(-1)`, and `nexo_crash.log` passed. 30s screencast explicitly waived by owner (analogous to `+103`).

Separate open items (do not conflate with Slice B):
- `T7` / preload error: TECNO KJ5 `adb logcat` observed `ExoPlayer` `UnrecognizedInputFormatException` during `_inactivePlayer` preload in `syncQueue()`, blocking playback of valid adjacent AAC tracks with `"Failed to sync queue to OS."`.
- `N1`: indexing error feedback regression.
- `T9`: metadata/cover extraction verified working on TECNO KJ5 (`3,517/3,533` covers), formal P0 checklist & `readAllMetadata`-during-covers follow-up open.

Unverified: real remote GitHub Release publication.
Maintenance pending: Node.js 20/24 warnings, setup-java v4→v5, ubuntu-latest→Ubuntu 26.

Next: merge `fix/slice-b-queue-end` PR to `main`, then begin Phase 0 / Task 0.2 — Restore Safety (characterization tests first; 30s screencast agreed for Task 0.2).