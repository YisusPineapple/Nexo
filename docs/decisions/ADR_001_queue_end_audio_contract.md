# ADR-001: Queue-End Audio Engine Contract, B3 Closure Terms, and Fix 5 Policy

- **Status:** Ratified. Implemented and closed in `9a1f503` (Slice B, PR #3). Verification history is in `STATUS.md`.
- **Baseline commit:** `9202eb0` (`origin/main`, incorporating `ddce8bc`, `038c8b4`, and `bfbf42d`)
- **Owner:** Jesús Piña
- **Scope:** Resolves the formal decision-record requirement listed in the pre-consolidation `docs/state/NEXT_TASK.md` (history: `git show 7caea9a:docs/state/NEXT_TASK.md`) ("Required before B4 / H3 closure", items 1 & 5) and formalizes B3 acceptance terms. Does not close B4 / H3 by itself.

---

## 1. Context

Commit `038c8b4` (+113) implemented fixes for audit findings F1 and F7 in `NexoAudioHandler` and extracted `PlaybackQueueCallbacks`, leaving inline code comments citing `§10.1`, `§10.2`, `§10.3`, `§10.4`, `§10.7`, and `Fix 5` without a written decision record in the repository.

---

## 2. Ratified Decisions (§10)

The following design decisions are formally ratified as normative for `NexoAudioHandler`, `PlaybackQueueCallbacks`, and `PlaybackController`, strictly scoped to these points:

- **§10.1 — Single shared serializer:** `onQueueAdvanced` and `onQueueEnded` MUST run through the same `SerializedTaskQueue` instance (FIFO). An `advanced` callback enqueued before `ended` must never commit after the finished state.
- **§10.2 — Active-player-only completion:** Completion events on `_playerA` and `_playerB` MUST verify `identical(player, _activePlayer)` (alongside `!_isTransitioning`) so stale `completed` events from an outgoing player never advance or terminate the queue.
- **§10.3 — Fire-and-forget callbacks with robust handler:** Engine callbacks (`onQueueAdvanced`, `onQueueEnded`) remain `void` fire-and-forget. Concurrency and consistency safety are provided by the shared FIFO serializer, finished-queue guards (`currentIndex < 0`), the engine `_isEnded` latch, and synchronous state commit (`writeQueue`) before awaiting persistence (`saveQueue`).
- **§10.4 — Engine index retention and `syncQueue()` latch safety:** While `_isEnded == true`, the engine retains `_currentIndex` at the last valid track (deliberate divergence from Domain's `-1`). Re-entry occurs only through explicit load with a valid track (`syncQueue` with `0 <= currentIndex < songs.length`, or `loadDirectly`). In addition, `syncQueue()` MUST preserve `_isEnded = true`, stop players cleanly as needed, and never index `_queue[currentIndex]` or reactivate a finished queue when given a negative or out-of-range `currentIndex`.
- **§10.7 — No-op transport on finished queue:** `play()`, `advanceToNext()`, and `advanceToPrevious()` are deliberate no-ops while `_isEnded == true`.

No other audio-engine design choices outside §10.1, §10.2, §10.3, §10.4, and §10.7 are modified or ratified by this record.

---

## 3. B3 Acceptance and Documented Test Limitation

- **Decision:** B3 (serialized queue advancement introduced in `ddce8bc`) is **accepted as closed** on the contractual seam coverage provided by:
  - `test/presentation/providers/serialized_task_queue_test.dart`
  - `test/presentation/providers/playback_queue_callbacks_test.dart`
- **Explicit limitation (mandatory preservation):** No fails-before regression test exists against the `PlaybackController` implementation prior to `ddce8bc` (because the `PlaybackQueueCallbacks` seam did not exist pre-fix). This coverage MUST NOT be presented as a full reproduction of the historical bug or as proof that every concurrency path in `PlaybackController` is covered.

---

## 4. Fix 5 Policy (Discarded `Result` Values in `PlaybackQueueCallbacks`)

- **Decision:** **Option 5A — Implement local logging in Slice B.**
- **Requirements:**
  1. `Err` results returned by `saveQueue` and `stopEngine` in `PlaybackQueueCallbacks` MUST be logged locally via `CrashLogger.logEvent(...)` without throwing exceptions and without logging sensitive or unnecessary data.
  2. An `Err` from `saveQueue` inside `onEnded()` MUST NOT block or skip calling `stopEngine()`.
  3. Required unit tests in `test/presentation/providers/playback_queue_callbacks_test.dart`:
     - Logs error when `saveQueue` returns `Err`.
     - Still executes `stopEngine` when `saveQueue` returns `Err` inside `onEnded`.
     - Logs error when `stopEngine` returns `Err`.
     - Logs error and preserves behavior in `onAdvanced` when `saveQueue` returns `Err`.

---

## 5. Remaining Slice B Gates Before B4 / H3 Closure

B4 / H3 remains **OPEN** until all of the following are evidenced:
1. Reproduction tests + minimal fixes for `syncQueue(-1)` (across engine and callers including `PlayQueueUseCase._advance()`) and F2 (`_completeCrossfade()` + active crossfade during `_repeatMode` changes).
2. `Fix 5` implementation and unit tests (Section 4 above).
3. `B1` symmetry `Err` tests (`getAllQueues`, `deleteQueue`) in `playback_repository_impl_test.dart`.
4. Verification/resolution of the `[VERIFICAR]` comment in `nexo_audio_handler.dart` with evidence.
5. Physical Android verification on TECNO Spark 20 (Helio G85): queue-end teardown, no phantom mini-player, no premature end, and 30-second screencast (`AGENTS.md` §6).
6. State documentation updated (`CURRENT_STATE.md`, `CURRENT_BLOCKERS.md`, `NEXT_TASK.md`, `AI_CONTEXT.md`, `ARCHITECTURE.md`) with execution evidence before handoff to Phase 0 / Task 0.2. Now consolidated into `STATUS.md`; the listed files are in git history.
