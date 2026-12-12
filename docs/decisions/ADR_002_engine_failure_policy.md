# ADR-002: Audio Engine Failure Policy, Crossfade Interruption Rules, and Error Recovery Ownership

- **Status:** Ratified (accepted by owner). Implementation tracked in **T7** (`STATUS.md §3`, `§5`).
- **Baseline commit:** `371e0c1` (`origin/main`)
- **Owner:** Jesús Piña
- **Scope:** Resolves the five blocking design questions listed in `STATUS.md §4` to unblock **T7**. Extends `ADR-001` (queue-end audio contract) without modifying `ADR-001`'s ratified invariants (§10.1, §10.2, §10.3, §10.4, §10.7).

---

## 1. Context

During T7 pre-audit and physical testing on TECNO KJ5 (Android 13 / AndroidXMedia3 1.4.1), three gaps surfaced in `NexoAudioHandler`, `AudioPlayerRepositoryImpl`, `HandlePlaybackErrorUseCase`, and `PlaybackController`:

1. `NexoAudioHandler.syncQueue()` awaits `_loadSongIntoPlayer(_inactivePlayer, _queue[nextIndex])` without isolation, so an `UnrecognizedInputFormatException` on the upcoming track aborts playback of an already-valid current track with `"Failed to sync queue to OS."`
2. `_abortCrossfade()` silences `_inactivePlayer` (`setVolume(0.0)`) without pausing, stopping, or resetting its position, leaving the incoming track advancing silently in the background when `seek()` interrupts an active crossfade.
3. `HandlePlaybackErrorUseCase` exists in `lib/domain/usecases/` with no caller in `lib/presentation/` or error stream from `lib/data/`, and lacks a circuit breaker against consecutive failing tracks.

---

## 2. Ratified Decisions

### Decision 1 — Failed-Preload Policy (`_inactivePlayer`)

Preloading the next track onto `_inactivePlayer` (inside `syncQueue()`, `_instantSkip()`, `_completeCrossfade()`, and `advanceToPrevious()`) is **best-effort** and MUST NEVER fail or abort the active track.

- Every preload attempt on `_inactivePlayer` MUST be isolated in `try/catch`.
- On preload failure:
  1. Stop `_inactivePlayer` cleanly so its slot remains `ProcessingState.idle` with volume `0.0`.
  2. Log the failure locally (`CrashLogger.logEvent` / `developer.log`) without unnecessary sensitive path leakage.
  3. Do NOT propagate `Err` from `syncQueue()` / `updateQueue()` and do NOT emit onto the playback error stream for an inactive-slot preload.
- Active-track failure evaluation is deferred until that track is actually promoted to become the active track (by natural end or explicit skip). Because `_inactivePlayer` stays `idle` after a failed preload, `_startCrossfade()` already skips crossfading, and `_instantSkip()` / `advanceToNext()` MUST detect an `idle` target player and attempt an on-demand load (triggering Decision 2 / Decision 5 if that load fails) rather than calling `.play()` on an unloaded player.

### Decision 2 — Bounded Auto-Skip on Decode Failure (Circuit Breaker)

Playback errors are classified via `PlaybackFailureReason` (`lib/core/error/failures.dart`):

- **`PlaybackFailureReason.engineError`** (`PlayerInterruptedException`, output device loss, platform/channel error): **never auto-skip.** Preserve safe stopped/paused state, reset the consecutive-failure counter, and surface the `PlaybackFailure` immediately.
- **`PlaybackFailureReason.decodeError`** (`PlayerException`, `UnrecognizedInputFormatException`, corrupt container/codec, missing file on active load/playback): auto-skip up to a **strict bounded limit**:
  - **Consecutive-failure cap:** `maxConsecutiveDecodeErrors = min(5, queue.length)`.
  - **Reset condition:** The counter resets to `0` as soon as any track loads cleanly and reaches `ProcessingState.ready` (or begins valid playback), or when the user explicitly opens/switches a queue.
  - **`RepeatMode.one` guard:** If `repeatMode == RepeatMode.one` and the repeated track fails with `decodeError`, do NOT retry the same track; halt immediately and surface the `PlaybackFailure`.
  - **Trip / queue-end behavior:** When the consecutive-failure budget is exhausted (or `RepeatMode.off` advances past the last song to `currentIndex = -1`), stop playback cleanly (`stop()`), persist consistent queue state, and surface the last `PlaybackFailure`.

### Decision 3 — Index Ownership (`_getNextIndex` vs `PlaybackQueue`)

- **Persistent Domain truth:** `PlaybackQueue` (`lib/domain/entities/playback_queue.dart`) owns the canonical queue order, `currentIndex`, `repeatMode`, `shuffleEnabled`, and `preShuffleOrder`.
- **Synchronous engine read-ahead:** `NexoAudioHandler` retains `_getNextIndex()` and `_getPreviousIndex()` strictly for synchronous dual-buffer preloading, crossfade scheduling, and background transport controls (`skipToNext` / `skipToPrevious`) while `_isEnded == false`, matching `PlaybackQueue`'s `RepeatMode` rules (and retaining `_currentIndex` while ended per `ADR-001 §10.4`).
- **Synchronization rules:**
  - Normal engine-driven advances report `onQueueAdvanced` / `onQueueEnded` through `PlaybackQueueCallbacks` and `SerializedTaskQueue` (`ADR-001 §10.1`).
  - Domain/controller-driven mutations (explicit jumps, shuffle/repeat changes, reorder, and error-recovery skips under Decision 5) update `PlaybackQueue` first, persist it, and synchronize the engine via `syncQueue()` (`AudioPlayerRepository.updateQueue`), ensuring `NexoAudioHandler._queue` is never truncated to a single-song queue by `loadDirectly()` during error recovery.

### Decision 4 — `seek` and `skip` During Crossfade (`_isTransitioning == true`)

- **`seek(position)` during active or frozen crossfade (`_isTransitioning == true` or `_frozenProgress > 0.0`):**
  1. Cancel `_crossfadeTimer` and reset `_isTransitioning = false`, `_frozenProgress = 0.0`, and `_crossfadeProgress = 0.0`.
  2. Restore `_activePlayer` volume to its normalized ReplayGain level (`_gainA` / `_gainB`).
  3. Stop/reset `_inactivePlayer` cleanly so it NEVER continues playing silently at volume `0.0` in the background; if `nextIndex != null`, re-preload `_queue[nextIndex]` paused at `Duration.zero` with volume `0.0` (best-effort under Decision 1).
  4. Seek `_activePlayer` to `position`.
- **`skipNext` (`advanceToNext`) / `skipPrevious` (`advanceToPrevious`) during active crossfade:**
  1. Abort crossfade immediately (timer and flags cleared).
  2. Stop the outgoing player cleanly.
  3. Activate the target track from `Duration.zero` at its normalized ReplayGain volume (loading on demand if its preload had failed under Decision 1) and prepare the new `_inactivePlayer` preload (best-effort).

### Decision 5 — Error Recovery Ownership: Option 5A (Wire `HandlePlaybackErrorUseCase`)

**Option 5A** is ratified: `HandlePlaybackErrorUseCase` remains the Domain coordinator for reacting to playback failures and MUST be wired into the playback pipeline (`AGENTS.md §2`).

1. **Data (`NexoAudioHandler` + `AudioPlayerRepository`):**
   - `AudioPlayerRepository` exposes `Stream<PlaybackFailure> get errorStream` backed by `NexoAudioHandler`.
   - Active-track load or runtime decode/engine failures emit typed `PlaybackFailure` instances onto `errorStream` (inactive preloads never emit here per Decision 1).
2. **Domain (`HandlePlaybackErrorUseCase`):**
   - Keeps `engineError` un-retried (`Err(params.error)`).
   - Handles `decodeError` by advancing `PlaybackQueue` (honoring Decision 2's `RepeatMode.one` guard), persisting the updated queue, syncing the full queue to the engine (`updateQueue` instead of truncating `_queue` with `loadDirectly`), and resuming playback if `currentSong != null`.
3. **Presentation (`PlaybackController` + `SerializedTaskQueue`):**
   - `PlaybackController` subscribes to `AudioPlayerRepository.errorStream` and serializes error-recovery invocations through the same `_advanceQueue` (`SerializedTaskQueue`, `ADR-001 §10.1`) used by `PlaybackQueueCallbacks`, preventing races between normal track advances, queue end, and error recovery.
   - `PlaybackController` maintains the stateful consecutive-decode-failure counter (Decision 2) and exposes terminal/unrecoverable failures to the UI.

---

## 3. T7 Implementation Scope Unlocked by This Record

1. Isolate `_inactivePlayer` preloads in `NexoAudioHandler` (Decision 1).
2. Fix `_abortCrossfade()` / `seek()` / skip cleanup during crossfade transitions (Decision 4).
3. Add `errorStream` to `NexoAudioHandler` / `AudioPlayerRepository`, handle `idle`-slot on-demand load in `_instantSkip()`, and log format/decode failures cleanly (Decisions 1 & 5).
4. Update `HandlePlaybackErrorUseCase` to preserve the full queue (`updateQueue`) and enforce the `RepeatMode.one` guard, and wire `errorStream` + circuit breaker into `PlaybackController` via `_advanceQueue` (Decisions 2, 3, & 5).
5. Add automated unit tests covering Decisions 1–5 and run a format-decode audit across Android, Linux, and Windows (`STATUS.md §5` T7).