# Current state

## Baseline anchors

- `origin/main` anchor: `9202eb0` (PR #2 `profile/scan-timing`, after PR #1 `8f0bb87` and docs reconciliation `bfbf42d`), version `0.0.12-beta+114`.
- Slice B hardening branch: `fix/slice-b-queue-end` (branched from `9202eb0`, pending PR merge to `main`).
- Toolchain pinned in `9669e61`: Flutter 3.44.7 / Dart 3.12.2 (`archive 3.6.1`, `drift 2.34.3`, `sqlite3 3.5.0`). Drift `schemaVersion = 17`.
- Local verification on `fix/slice-b-queue-end`: `flutter analyze` clean (0 issues); `flutter test` **283 passed + 1 skipped** (260 at `9202eb0` + 23 Slice B tests).
- Physical Android verification on TECNO KJ5 (`android-arm64`, Android 13 API 33, `--profile`): Scenarios 1, 2, 3 (cold start + re-entry on valid tracks), and 4 (`nexo_crash.log` clean for Slice B) passed. 30-second screencast explicitly waived by owner (analogous to `+103`).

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

- §9 strict monotonic increase satisfied across all commits (`pubspec.yaml` `+114` stays unchanged as local-build fallback per `AGENTS.md` §9).
- `c2422f5` is not self-consistent without `fa92796` (working-tree desync admitted in fa92796 message).

## Slice B status (`fix/slice-b-queue-end`) — closed

- **ADR-001 (`docs/decisions/ADR_001_queue_end_audio_contract.md`):** Formalized owner ratification of §10.1, §10.2, §10.3, §10.4 (refined for negative/invalid `syncQueue` indices), and §10.7; formal B3 acceptance with documented limitation; Fix 5 Option 5A decision.
- **B1:** Closed on evidence (`getAllQueues` and `deleteQueue` DB-closed `Err` tests added to `test/data/repositories/playback_repository_impl_test.dart`; 18/18 passed).
- **B2:** Closed on evidence.
- **B3:** Formally accepted as closed in `ADR-001` on `serialized_task_queue_test.dart` + `playback_queue_callbacks_test.dart` (documented limitation: no pre-`ddce8bc` fails-before test against old `PlaybackController`).
- **Fix 5 (Option 5A):** Implemented in `PlaybackQueueCallbacks` (`CrashLogger.logEvent` via injectable `QueueCallbackLogEvent` seam; logs `Err` on `saveQueue`/`stopEngine` without sensitive data and without blocking `stopEngine()` in `onEnded`). Covered by 4 new unit tests in `playback_queue_callbacks_test.dart`.
- **B4 / H3 (`syncQueue(-1)` & `F2` & `dispose()`):**
  - Introduced minimal `NexoAudioPlayerPort` test seam + `NexoAudioHandler.forTest` in `lib/data/audio/nexo_audio_handler.dart` (no `MethodChannel` mocking).
  - `syncQueue()` now validates `currentIndex < 0 || currentIndex >= _queue.length`, preserves `_isEnded = true`, aborts crossfade, stops non-`idle` players, clears `mediaItem`, and sets `playbackState` idle.
  - `syncQueue()` also calls `_abortCrossfade()` when `_isTransitioning` is active even if `isSameSong == true` (fixing live `RepeatMode.all -> one -> off` mid-fade collisions).
  - `_completeCrossfade()` checks `nextIndex == null` before stopping `_activePlayer` or flipping slots, preventing `_currentIndex++` out-of-bounds `RangeError`.
  - `dispose()` cancels all player/stream subscriptions (`_playerAStateSub`, `_playerBStateSub`, `_positionSub`, `_durationSub`, `_playingSub`, `_playbackEventSub`, `_playingEventSub`) before closing `StreamController`s.
  - All 6 caller routes to `syncQueue(-1)` (`PlayQueueUseCase._advance`, `SwitchQueueUseCase`, `PlaybackController.build`, `toggleShuffle`, `toggleRepeatMode`, `reorderQueue`) covered by tests in `nexo_audio_handler_test.dart`, `nexo_audio_handler_probe_test.dart`, `finished_queue_sync_repro_test.dart`, and `playback_controller_finished_queue_test.dart` (plus F7 stale inactive-player completion test).
  - Closed with explicit owner waiver of the 30s screencast (`ADR-001` §5 item 5 visual recording waived by owner, analogous to `+103`).
- **`[VERIFICAR]` cleanup:** Removed AI-artifact comment above `gainFactor` in `nexo_audio_handler.dart` (`double.clamp` returns `double`; `flutter analyze` clean).

## Device verification & separate findings (TECNO KJ5, Android 13)

- **Queue-end & crossfade (B4/H3):**
  - Scenario 1 (`RepeatMode.off`, no crossfade): natural end closed `NowPlayingScreen` and `MiniPlayer`, notification did not resurrect, headset Play/Next did not restart track 1.
  - Scenario 2 (`RepeatMode.all -> one -> off` during active crossfade on last track — F2): no crash, track finished cleanly, UI & notification tore down with no resurrection.
  - Scenario 3 (cold start after finished queue + re-entry): cold start clean with no phantom mini-player; valid tracks play cleanly.
  - Scenario 4 (`nexo_crash.log`): zero `RangeError`, `Bad state`, or `PlaybackQueueCallbacks` errors.
  - Visual recording note: 30s screencast waived by owner (no video artifact attached; physical behavior observed manually on device).
- **Observed pre-existing preload/codec bug (distinct from Slice B, tracked under T7 / error resilience):**
  - Tapping one specific track (or valid AAC tracks immediately preceding it alphabetically) surfaced `"Failed to sync queue to OS."`
  - `adb logcat` captured `androidx.media3.exoplayer.source.UnrecognizedInputFormatException` (AndroidXMedia3 1.4.1) on that file and on `_inactivePlayer` preloading `nextIndex` inside `NexoAudioHandler.syncQueue()`.
- **Observed T9 scan telemetry (`nexo_crash.log`, 3,533 files on TECNO KJ5):**
  - `pasada=scan`: `wall_ms=1361306` (~22.7 min), `amr.readMetadata=1920.9 s` cumulative, `amr.readAllMetadata=1746.8 s` cumulative (2,437 files).
  - `pasada=covers`: `wall_ms=1188009` (~19.8 min), `3,517/3,533` covers extracted (`amr.readAllMetadata` also ran 2,437 times = `840.7 s` cumulative during cover pass; `flushBatch` called 1,266 times).

## Test-count reconciliation

- `038c8b4`: 258 passed + 1 skipped.
- `9202eb0` (`7a851f7`): +2 tests in `metadata_datasource_test.dart` = 260 passed + 1 skipped.
- `fix/slice-b-queue-end`: +2 (`playback_repository_impl_test.dart`), +4 (`playback_queue_callbacks_test.dart`), +8 (`nexo_audio_handler_test.dart`), +3 (`nexo_audio_handler_probe_test.dart`), +2 (`finished_queue_sync_repro_test.dart`), +4 (`playback_controller_finished_queue_test.dart`) = **283 passed + 1 skipped** (`song_repository_pagination_benchmark_test.dart` under `@Skip`).