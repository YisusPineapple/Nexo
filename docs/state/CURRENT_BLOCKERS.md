# Current blockers

## Resolved (through 73a91ac, PR #4)

- Remote CI verification (Run #99) and unified build numbering (8f0bb87, PR #1).
- Version reconciliation (+105 through +114).
- Drift multiple-AppDatabase warnings: benign false positives (T2.1 and backup_repository_impl_test.dart).
- Slice B (9a1f503): ADR-001, B1, B2, B3, Fix 5, B4/H3 (syncQueue(-1), F2, dispose(), [VERIFICAR]) closed.
- Task 0.2 — Restore Safety: merged to main via PR #4 (fca7306 → 73a91ac, 2026-12-05). Full record in ARCHITECTURE.md §3.
- State-doc reconciliation after the Task 0.2 merge (this commit): anchors updated to 73a91ac; stale "pending PR merge" wording removed.
- pubspec.lock tracked; audio_metadata_reader pinned at 1.8.0 for CI and fresh checkouts.

## Open blockers / decision gates

- Real remote GitHub Release publication: unverified. CI artifacts are not a hosted release claim.
- T9 P0 formal smoke-test sign-off: metadata + 3,517/3,533 covers observed on TECNO KJ5 (nexo_crash.log); formal checklist and the pasada=covers redundant amr.readAllMetadata follow-up (840.7 s cumulative CPU, 2,437 calls) still open.
- ADR-002 (engine failure policy): not written. Required before T7 engine work. Must decide: failed-preload policy, bounded auto-skip on decode failure, index ownership (_getNextIndex vs PlaybackQueue), seek/skip during crossfade, and whether HandlePlaybackErrorUseCase is wired or deleted.

## Open items (not blockers)

- T7 / preload error isolation (UnrecognizedInputFormatException): observed on TECNO KJ5 adb logcat (AndroidXMedia3/1.4.1); syncQueue aborts valid tracks when the _inactivePlayer preload of nextIndex hits an unreadable file ("Failed to sync queue to OS.").
- N1: indexing error feedback regression — untouched; regression test + screencast required.
- Notification channel mismatch: main.dart uses io.github.yisus.nexo.channel.audio.v7 while MainActivity.kt creates/inspects v8; Notification Diagnostics describes the wrong channel. Align to v7 (migrating to v8 would orphan user settings). Device verification only on TECNO KJ5.

## Historical evidence note

"259 tests passing" (2026-09-21) is not reconcilable with historical static counts; annotation only. Current verified baseline on main (73a91ac): 309 passed + 1 skipped.