# Current blockers

## Resolved (through `fix/slice-b-queue-end`)

- Remote CI verification (Run #99) and unified build numbering (`8f0bb87`, PR #1).
- Version reconciliation (`+105` through `+114`).
- Drift T2.1 warning diagnosed as benign false positive.
- **ADR-001 (`docs/decisions/ADR_001_queue_end_audio_contract.md`):** §10.1, §10.2, §10.3, §10.4, §10.7 formally ratified; Fix 5 Option 5A decided.
- **B1:** Closed including symmetry `Err` tests for `getAllQueues` and `deleteQueue` (`playback_repository_impl_test.dart`).
- **B2:** Closed on evidence.
- **B3:** Formally accepted as closed in `ADR-001` (with documented pre-`ddce8bc` test limitation).
- **Fix 5:** Implemented in `PlaybackQueueCallbacks` with 4 unit tests.
- **`syncQueue(-1)` & `F2` & `dispose()` & `[VERIFICAR]`:** Fixed in `NexoAudioHandler`, reproduced red-to-green in unit/handler tests (`283 passed + 1 skipped`), and verified on physical TECNO KJ5 (Android 13, `--profile`) for queue-end teardown, live crossfade `all -> one -> off`, and finished-queue cold start.

## Open blockers / decision gates

- **B4 / H3 final PR closure gate:** Confirm/attach 30s screencast (`AGENTS.md` §6), commit and merge `fix/slice-b-queue-end` (excluding `.vscode/`), then hand off formally to Phase 0 / Task 0.2.
- **Real remote GitHub Release publication:** Unverified.
- **T9 P0 formal smoke-test sign-off:** Metadata + 3,517/3,533 covers observed extracted in TECNO KJ5 `nexo_crash.log`; formal T9 smoke checklist & performance follow-up (`readAllMetadata` running inside `pasada=covers`) still open.

## Open items (not Slice B blockers)

- **Codec/preload error (`UnrecognizedInputFormatException`):** Observed on TECNO KJ5 `adb logcat`; `syncQueue` fails valid tracks when `_inactivePlayer` preloading `nextIndex` hits an unreadable file (`"Failed to sync queue to OS."`). Tracked under `T7` / decode-error resilience.
- **N1:** Indexing error feedback regression — untouched; test + screencast required.

## Historical evidence note

- "259 tests passing" (2026-09-21) not reconcilable with historical static counts; preserve as annotation only. Current verified baseline on `fix/slice-b-queue-end` is **283 passed + 1 skipped**.

## Next planned task

- Close PR/screencast gate for Slice B (`fix/slice-b-queue-end`), then begin **Phase 0 / Task 0.2 — Restore Safety** starting with characterization/regression tests verifying backup/restore hypotheses before production edits.