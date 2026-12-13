# STATUS

This is the only document that tracks what is open, closed and next.
Design lives in `ARCHITECTURE.md`. Rules live in `AGENTS.md` (governance)
and `CONVENTIONS.md` (code). History lives in git (section 8).

How to update this file: `AGENTS.md` §12.

## 1. Verification

- **Code anchor:** `a19a54a` (pending bump to T7 commit hash on next anchor pass).
- **HEAD before T7:** `a19a54a`.
- **Check the anchor before relying on it:**
  `git diff --stat a19a54a..HEAD -- lib test android pubspec.yaml`
  must print nothing for the anchor to remain valid. Run
  `flutter analyze` and `flutter test` on HEAD after changes and move the
  anchor on the next verification pass.
- **Version:** `0.0.12-beta+114` (`AGENTS.md` §9). The `+N` suffix is not
  bumped per commit.
- **Drift `schemaVersion`:** 17.
- **Toolchain:** Flutter 3.44.7, Dart 3.12.2; `archive` 3.6.1, `drift` 2.34.3,
  `sqlite3` 3.5.0. `pubspec.lock` is tracked and resolves
  `audio_metadata_reader` 1.8.0.
- **`flutter analyze`:** 0 issues (verified on local tree prior to T7 commit).
- **`flutter test`:** 353 passed, 1 skipped (verified on local tree prior to T7 commit; confirm exact output on `flutter test` run). The skipped entry is the opt-in benchmark file (`@Tags(['benchmark'])`, see `dart_test.yaml`).
- **Date of prior baseline run (`d134694`):** not recorded.
- The figure "259 tests passing" (2026-09-21) does not reconcile with static
  counts. Do not use it.

## 2. Minimum reading

- Every task: `AGENTS.md`, then this file.
- Design or architecture questions: `ARCHITECTURE.md`.
- Code changes: `CONVENTIONS.md`.
- Why a decision was made: `docs/decisions/`. ADR-001 covers the queue-end
  audio contract; ADR-002 covers engine failure policy and crossfade
  interruption rules.

## 3. Now

All active Sprint 9 / Phase 0 code items in the queue (`Fase 0`, `Fase 1a/1b/2/3`,
`N1`, `ADR-002`, `T7` engine policy) are implemented and unit-tested. Next:

1. **Batched physical device verification pass (TECNO KJ5 + desktop):**
   - **T9 P0 formal sign-off:** measure single-pass `scan_profile` on TECNO KJ5.
   - **N1:** 30-second screencast of indexing error feedback.
   - **Fase 1b:** 30-second screencast of Clear Cover Art Cache + Force Rescan.
   - **T2:** RAM measurement (≤120 MB Android, ≤250 MB Linux) + 30-second
     scroll / alphabetical jump / search screencast.
   - **T7:** platform format-decode audit with Media3 1.4.1 on TECNO KJ5.
2. **Next backlog ticket after device verification:** `T5`, `T8`, or Vorbis
   double-read optimization (section 5).

## 4. Gates and blockers

- **T9 P0 formal sign-off: open.** Code optimization completed in Fase 2
  (`ec2eceb`, verified on TECNO KJ5: `pasada=covers` logged
  `amr.readAllMetadata llamadas=0`, `489.6 s` `readMetadata` for 1,489 covers,
  `wall_ms=366763`; `pasada=scan` logged `wall_ms=1251926`/`1311437` on 3,571
  tracks) and followed by single-pass scan unification (`bcb31af`, eliminating
  the second `pasada=covers` file-open pass). Formal sign-off and
  post-single-pass `scan_profile` measurement on TECNO KJ5 pending next device
  run.
- **Release publication (`v*`): not verified.** CI artifacts are not a hosted
  release. Before tagging, run the 64-bit check on `lib/arm64-v8a/*.so`
  (`AGENTS.md` §7) and verify the published release.

## 5. Backlog (not blocking)

- **N1: indexing error feedback (pending device screencast).** Code, provider
  re-entry guard, `LibraryHubScreen` `AsyncError` banner (Retry/Dismiss),
  `SettingsScreen` error SnackBar, and unit/widget regression tests (`e89a7ae`,
  `c2fa4ae`: `library_providers_test.dart`, `library_hub_screen_test.dart`) are
  verified locally and in CI; remains open until the 30-second device
  screencast (`AGENTS.md` §6, §10) is recorded.
- **T2 device verification.** Carried over from T2. Measure RAM during
  continuous scroll: at most 120 MB on Android, at most 250 MB on a Linux
  release build. Record a 30-second screencast of scroll, alphabetical jump
  and search. Pending since T2 (`docs/sprints/Sprint9_P0_T2.md` §8).
- **Clear Cover Art Cache UI verification (Fase 1b).** Wired
  `settings_screen.dart` through `SettingsController.clearCoverArtCache()` and
  `ClearCoverArtCacheUseCase`; data/domain/mapper logic verified by unit tests,
  but manual UI tap / 30-second screencast (`AGENTS.md` §6) is pending and not
  claimed device-verified.
- **T7 platform format-decode audit (pending device verification).** ADR-002
  preload isolation, crossfade seek/skip cleanup, and Option 5A bounded
  auto-skip (`HandlePlaybackErrorUseCase` + `errorStream`) are implemented and
  unit-tested; remaining work is verifying the format-decode matrix across
  TECNO KJ5 (AndroidXMedia3 1.4.1), Linux, and Windows on real media.
- **T4.** No reliable source or Git evidence recovered. Recorded as an
  evidence gap. Do not invent scope.
- **T5.** Pagination of `multiArtistSongsProvider` and `genreSongsProvider`
  (`lib/presentation/providers/grouped_library_providers.dart`), and migration
  of the detail screens to `itemExtent`. Renamed from "T3" in
  `Sprint9_P0_T2.md` §9.
- **T6.** Multi-artist and multi-genre UI. The data layer supports it; the UI
  and the queries do not exist yet.
- **T8.** Audit audio resampling and the RAM profile of each quality tier
  against the 120 MB ceiling.
- **T9.1.** Research only: Rust with `lofty` through `flutter_rust_bridge`, if
  a measured benefit justifies the ABI, maintenance and distribution costs. Not
  a decision.
- **Double Vorbis/FLAC metadata read in `pasada=scan` (measured finding).**
  TECNO KJ5 `scan_profile` on `ec2eceb` showed `amr.readAllMetadata`
  consuming 1,607–1,721 s (~47% of `amr` worker CPU time) across 2,475
  Vorbis/FLAC files due to opening each file twice (`readMetadata` +
  `readAllMetadata`). Single-pass (`bcb31af`) removes the separate
  `pasada=covers` pass; halving the remaining Vorbis/FLAC scan time is a
  separate follow-up.
- **Audio engine refactor (`NexoAudioHandler`).** Crossfade state is spread over
  `_isPlayerAActive`, `_isTransitioning`, `_isSkipping` and the pseudo-state
  `_frozenProgress > 0.0`. No ticket ID yet.
- **Cover cache orphan `.part` files (Fase 1a limit).** `MetadataDatasource.cacheCoverArt`
  writes to `<coverId>.jpg.<suffix>.part` and renames atomically. If the
  process is killed between write and rename, an orphan `.part` file stays on
  disk (never returned as a valid cover, not automatically cleaned up).
- **Unreadable audio files in cover pass (Fase 1a limit).** `readFailed` retry
  was intentionally omitted by owner decision so genuinely corrupt files (e.g.
  `07_corrupt.mp3`) are not re-parsed on every scan on Helio G85;
  unreadable files stay marked `hasNoCover = true`.
- **Verify: renamed, moved and missing files.** The scanner upserts on
  `file_path`, so a renamed or moved file is inserted as a new row, and nothing
  removes the old one. Two comments say otherwise, and the packed sources do not
  support either: `lib/domain/value_objects/song_id.dart` says ids stay stable
  across renames and moves, and `lib/data/local/tables/songs_table.dart` says
  missing files are flagged through `isMissing`, but no code sets `isMissing` to
  true. Decide the intended behavior, test it, then correct the comments in a
  code commit.
- **CI maintenance.** Node.js 20/24 warnings; `setup-java` v4 to v5;
  `ubuntu-latest` to Ubuntu 26.
- **Drift test hygiene.** The multiple-`AppDatabase` debug warnings in the T2.1
  tests, in `song_repository_selective_upsert_test.dart` and in
  `backup_repository_impl_test.dart` are benign false positives. Optional
  cleanup.
- **Docs housekeeping.** This consolidation removes `docs/state/`. Still open:
  split `CONVENTIONS.md` if it grows past about 200 lines.
- **Deferred exploration.** Not tickets until T5, T6, T7, T8 and the engine
  refactor close: a rewrite of the audio engine in Rust, C++ or Zig; a
  bit-perfect path with an external USB DAC; MKV or MP4 as audio-only
  containers.

## 6. Closed

| Milestone | Commit or PR | Evidence |
|---|---|---|
| Hotfix phase, +102 to +104 | none | +103 (duplicate Hero tag crash) has no recorded screencast; not claimed device-verified. |
| Task 0.1: CI build numbering and release signing gates | `8f0bb87` (PR #1) | Local checks and Run #99 (`375b30e`). |
| Scan profiling and Vorbis-only ReplayGain gate | `7a851f7`, `9202eb0` (PR #2) | Scan-timing logs. |
| Slice B: queue-end contract (ADR-001) | `9a1f503` (PR #3) | 283 passed, 1 skipped at merge. TECNO KJ5 verified; screencast waived by the owner. |
| ADR-002: engine failure policy (unblocks T7) | `a19a54a` | Ratified in `docs/decisions/ADR_002_engine_failure_policy.md` (preload isolation, bounded 5-failure circuit breaker, index ownership, crossfade seek/skip cleanup, Option 5A `HandlePlaybackErrorUseCase` wiring). |
| T7 (engine policy): preload isolation, crossfade cleanup, and Option 5A recovery | pending anchor (post-`a19a54a`) | ADR-002 implemented and unit-tested (`nexo_audio_handler_test.dart`, `handle_playback_error_usecase_test.dart`, `playback_controller_error_recovery_test.dart`); `flutter analyze` 0 issues; `flutter test` 353 passed, 1 skipped. Physical TECNO KJ5 Media3 format audit pending device pass (section 5). |
| Task 0.2: Restore Safety | `fca7306`, merged as `73a91ac` (PR #4, 2026-12-05) | 309 passed, 1 skipped. TECNO KJ5 restore on Android 13; `nexo_task02.mp4`. |
| Fase 0, step 1: MainActivity channel aligned to `...channel.audio.v7` | `d134694` | 311 passed, 1 skipped. Notification Diagnostics on TECNO KJ5: `sdkInt=33`, `channelExists=true`, importance `DEFAULT`, `activeNotificationCountTotal=1`. |
| Fase 0, step 2: T9 fixture hygiene | `371e0c1` | `metadata_datasource_test.dart` and `song_repository_impl_test.dart` fail loudly on missing fixtures; recovery tests point to `02_mp3_no_rg.mp3` generated by `tool/generate_t9_fixtures.sh`; redundant `sample_with_metadata.mp3` removed; `flutter analyze` 0 issues; `flutter test` 340 passed, 1 skipped. |
| Fase 1a: keep failed cover writes retryable and write cover cache atomically | `94e5405` | Red before fix (`song_repository_cover_retry_test.dart`, `metadata_datasource_test.dart`). After fix: `flutter analyze` 0 issues; `flutter test` 314 passed, 1 skipped. |
| Fase 1b: selective scanner upsert and `ClearCoverArtCacheUseCase` | `132daa2` | Red before fix (`song_repository_selective_upsert_test.dart`). After fix: `flutter analyze` 0 issues; `flutter test` 324 passed, 1 skipped. Settings UI tap/screencast pending (section 5). |
| Fase 2: decouple readReplayGain from cover extraction pass | `ec2eceb` | `flutter analyze` 0 issues; `flutter test` 328 passed, 1 skipped; CI Run #133. TECNO KJ5 confirmed `amr.readAllMetadata llamadas=0` in `pasada=covers` (`489.6 s` `readMetadata` for 1,489 covers, `wall_ms=366763`; `pasada=scan` `wall_ms=1251926`/`1311437` on 3,571 songs). |
| Fase 3: unify metadata and cover extraction into single-pass scan | `bcb31af` | `flutter analyze` 0 issues; `flutter test` 331 passed, 1 skipped. Single-pass tests (`song_repository_selective_upsert_test.dart`, `song_repository_cover_retry_test.dart`, `song_repository_cover_replaygain_skip_test.dart`, `song_repository_impl_test.dart`, `song_mapper_test.dart`). TECNO KJ5 `scan_profile` single-pass run pending device measurement (section 4). |
| CI Windows `unzip` setup fix | `74739f7`, verified at `c2fa4ae` | GitHub Actions green across Quality gate, Android APK, Linux, and Windows EXE. |
| T1: stable song identity (`INTEGER PRIMARY KEY`) | schema 15 | `migration_v14_to_v15_test.dart`. |
| T2: reactive pagination, route A+A.1 | `57d9785` to `80dbf01` | OFFSET 10000, median 38.38 ms without the index and 1.27 ms with it. Device checks pending (section 5). |
| T2.1: batched cover writes | `2744227` | T2.1 benchmark, section 5.4 (recorded in `docs/sprints/Sprint9_P0_T2.md` §11): re-emisiones 14,000 to 280; wall clock 21.97 s to 1.65 s. |
| T3: SHA-256 cover cache key | version `+89`, 2026-09-17 | Linux dev box: 1,408 unique covers, zero duplicates across a restart. |
| T9: Android metadata reader fix (fix shipped) | `201bc3e` to `2809360` | TECNO KJ5 cover pass: 3,517 of 3,533. Formal sign-off open (section 4). |
| MiniPlayer repaint | none | Resolved by the `RepaintBoundary` in `home_shell.dart`. |

## 7. Sprint 9 closure criteria

Remove this section when Sprint 9 closes.

- Implementation is completed and verified, or stays explicitly open with a
  documented evidence gap.
- Acceptance criteria are checked against the code and measured output, not
  assumed from the narrative.
- Quality gates are run and recorded: `flutter analyze`, the target tests and
  benchmarks, and the hardware verification the task requires.
- No open P0 blocker at closure.
- Status, debt and documentation are updated after the change, including
  pending verification notes.
- Local verification, CI verification and a published release stay separate.
  No release claim without a verified hosted artifact.
- A condition that cannot be checked yet stays pending. It is not declared
  satisfied.

## 8. History

Everything before this consolidation remains in git. HEAD before the
consolidation was `7caea9a`:

- `git show 7caea9a:AI_CONTEXT.md`
- `git show 7caea9a:docs/state/CURRENT_STATE.md`: version table, test-count
  reconciliation, Task 0.2 closure record.
- `git show 7caea9a:docs/state/CURRENT_BLOCKERS.md`
- `git show 7caea9a:docs/state/NEXT_TASK.md`
- `git show 7caea9a:ARCHITECTURE.md`: sections 1, 2.6.1, 2.6.2 and 3, with the
  full evidence.
- Full commit list: `git log --oneline`.