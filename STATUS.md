# STATUS

This is the only document that tracks what is open, closed and next.
Design lives in `ARCHITECTURE.md`. Rules live in `AGENTS.md` (governance)
and `CONVENTIONS.md` (code). History lives in git (section 8).

How to update this file: `AGENTS.md` §12.

## 1. Verification

- **Code anchor:** `d4460e6` (last verified commit with `flutter analyze` + `flutter test` recorded; move after verifying this commit).
- **Check the anchor before relying on it:**
  `git diff --stat d4460e6..HEAD -- lib test android pubspec.yaml`
  must print nothing for the anchor to remain valid. Run
  `flutter analyze` and `flutter test` on HEAD after changes and move the
  anchor on the next verification pass.
- **Version:** `0.0.12-beta+114` (`AGENTS.md` §9). The `+N` suffix is not
  bumped per commit.
- **Drift `schemaVersion`:** 18.
- **Toolchain:** Flutter 3.44.7, Dart 3.12.2; `archive` 3.6.1, `drift` 2.34.3,
  `sqlite3` 3.5.0. `pubspec.lock` is tracked and resolves
  `audio_metadata_reader` 1.8.0.
- **`flutter analyze`:** 0 issues (verified on `d4460e6`, `2026-12-20`).
- **`flutter test`:** 405 passed, 1 skipped (verified on `d4460e6`,
  `2026-12-20`). The skipped entry is the opt-in benchmark file
  (`@Tags(['benchmark'])`, see `dart_test.yaml`).

## 2. Minimum reading

- Every task: `AGENTS.md`, then this file.
- Design or architecture questions: `ARCHITECTURE.md`.
- Code changes: `CONVENTIONS.md`.
- Why a decision was made: `docs/decisions/`. ADR-001 covers the queue-end
  audio contract; ADR-002 covers engine failure policy and crossfade
  interruption rules.

## 3. Now

Active queue, in order:

1. **Measure `MALLOC_ARENA_MAX=2 ./nexo` `smaps_rollup` on Linux Pentium E5800 and evaluate ADR-004** (realistic active-playback vs boot RAM ceilings on Android 2 GB / Pentium 4 GB).
2. **Next hygiene & platform steps (ordered):**
   - Linux runner icon & `"Nexo"` window title (`linux/runner/my_application.cc`, `linux/CMakeLists.txt`).
   - CI release gates (`AGENTS.md` §7 arm64 `.so` 64-bit check, bundle verbatim `LICENSE` + `OFL.txt`, remove unused `share_plus`, align `10 ms` vs `50 ms` worker delay in `AGENTS.md` §1, `dart format` in CI).
   - `T5` (SQL query + pagination for `multiArtistSongsProvider` and `genreSongsProvider`), orphan song policy (`is_missing = 1` vs delete), and configurable *For You* play-registration threshold.

## 4. Gates and blockers

- **Release publication (`v*`): not verified.** CI artifacts are not a hosted
  release. Before tagging, run the 64-bit check on `lib/arm64-v8a/*.so`
  (`AGENTS.md` §7), bundle verbatim `LICENSE` + `OFL.txt` texts, verify
  `media_kit` native FFmpeg/mpv license flags, and verify the published release.
- **Android 120 MB RAM ceiling (`AGENTS.md` §1):** measured on TECNO KJ5
  (`2026-12-20`): boot `pss_mb = 92.9 MB` (within ceiling); `img_cache_mb`
  dropped from `24.7 MB` to `5.1–9.9 MB` after `2950c0f`; active playback
  `pss_mb = 156.7–178.5 MB` (rapid library browsing peak `280.7 MB`, settling
  at `216–231 MB`). Requires **ADR-004** to decide boot vs active playback
  targets.
- **Desktop 250 MB RAM ceiling (`AGENTS.md` §1):** Pentium E5800 (`2026-12-19`)
  booted at `136.3 MB` RSS; active playback plateaued at `465.2 MB` (`2.9 MB`
  `img_cache`). `smaps_rollup` + `pmap -x` showed `Rss = 473 MB`,
  `Pss_Anon = 301 MB` (15 glibc arenas + dual `libmpv` + Dart), and
  `Pss_File = 114 MB` (including `libnvidia-*` + `nvidiactl` >54 MB). Needs
  `MALLOC_ARENA_MAX=2` `smaps_rollup` measurement and **ADR-004**.

## 5. Backlog (not blocking)

- **Surface failed-scan count in UI (SnackBar/summary).** `d4460e6` counts and
  logs scan failures safely via `CrashLogger` (`scan_errors`), while
  `SongRepository` still returns `Result<void, Failure>`. Expose a scan summary
  to presentation only if visual feedback is wanted beyond `CrashLogger`.
- **Crossfade pause: pending evidence and coverage.** The fix in `5a11e6b` /
  `a889d8a` passes analyze and tests, but three items stay pending:
  (a) the regression check that the second pause test fails with the
  `_isCrossfadePaused` / `_frozenProgress` guards removed from
  `_checkCrossfadeTrigger` (`AGENTS.md` §6) has not been run;
  (b) no test pauses after at least one crossfade timer tick (so
  `_frozenProgress > 0.0` is not exercised) and no test resumes with `play()`
  after a mid-crossfade pause;
  (c) no physical-device check of pausing and resuming during a crossfade
  (`AGENTS.md` §10).
- **Crossfade resume duration (unverified observation).** `play()` after a
  mid-crossfade pause calls `_startCrossfade(_getActualCrossfadeDuration())`,
  i.e. the full crossfade length, not the remaining time the original
  crossfade was started with. Confirm on a device or with a test whether the
  outgoing track can end before the fade completes.
- **Linux window icon & lowercase `"nexo"` title.** Taskbar and Alt-Tab show
  generic icon and `"nexo"`; requires `linux/runner/my_application.cc` and
  `linux/CMakeLists.txt`.
- **Desktop media controls / notifications (MPRIS on Linux, SMTC on Windows).**
  `AudioService.init` only wraps Android/iOS; evaluate dependency per
  `AGENTS.md` §7.
- **N1 / T2 / Fase 1b device screencasts.** Pending 30-second screencasts
  (`AGENTS.md` §6, §10).
- **T7 platform format-decode audit.** Standalone AC4 containers and full
  cross-platform matrix pending device pass (`CHIHIRO.mp4` and `id=2259 format=aiff`
  verified on TECNO KJ5).
- **T5.** SQL query + pagination for `multiArtistSongsProvider` and
  `genreSongsProvider` (detail screens already migrated to
  `SliverFixedExtentList` / `itemExtent: 72.0` in `2950c0f`).
- **Configurable *For You* scrobble threshold** (Last.fm-style e.g. `50%` / `4 min`
  vs full completion) + pluralization polish (`1 song` / `1 album` / `1 collab`).
- **Genres / Artist UX polish.** `maxLines: 2` / `Tooltip` for long genres, hide
  `AlphabeticalScrollView` rail on non-scrollable lists, side-by-side desktop
  header for Artist/Album details, and custom About/UI redesign.
- **Regression test for `watchSongsByFolder` prefix boundary** (`/music/Pop` vs
  `/music/Pop Rock/`) in `test/data/repositories/song_repository_impl_test.dart`.
- **Remove unused `share_plus` dependency** from `pubspec.yaml` + `pubspec.lock`.
- **Bundle full verbatim license texts** (`LICENSE` GPLv3 and Outfit `OFL.txt`).
- **Renamed, moved, deleted, and removed-folder songs.** Confirm policy
  (`is_missing = 1` + filtering vs transactional delete) and align docstrings
  in `song_id.dart` and `songs_table.dart`.
- **Process / CLI hygiene:** amend `AGENTS.md` §5 & `CONVENTIONS.md` if
  allowing targeted tool diffs, verify `repomix` ignores `*.g.dart` / `pubspec.lock`,
  add `dart format` check in CI, and check `setup-java` v5 / Node 24 CI warnings.
- **Real Equalizer DSP / T6 / T8 / T9.1 / Engine refactor / Drift test warnings.**
  Carried over as non-blocking backlog items. The `flutter test` output on
  `d4460e6` still prints the Drift "multiple `AppDatabase` instances" warning
  in `song_repository_impl_test.dart`, `song_repository_selective_upsert_test.dart`
  and `backup_repository_impl_test.dart`.
- **T4.** No reliable source or Git evidence recovered. Evidence gap.

## 6. Closed

| Milestone | Commit or PR | Evidence |
|---|---|---|
| Scan failed-file counting & safe CrashLogger logging | `d4460e6` (`2026-12-20`) | `flutter analyze` 0 issues; `flutter test` 405 passed, 1 skipped on `d4460e6` (`72 passed` in `metadata_datasource_test.dart` + `song_repository_impl_test.dart`, +6 tests). `_workerIsolateEntry` / `_buildSong` and `MetadataDatasource` (`onError`) count `FileNotFound`, `NotAFile`, `SongValidation`, worker errors, and corrupt metadata reads (`07_corrupt.mp3` fallback kept), logging `scan_errors` via `CrashLogger` without sensitive paths. |
| Crossfade pause re-trigger fix + lyrics `-0.1s` offset check | `5a11e6b`, `a889d8a` (`2026-12-20`) | `flutter analyze` 0 issues; `flutter test` 399 passed, 1 skipped on `a889d8a` with a clean tree. New tests in `nexo_audio_handler_test.dart`: pause during crossfade freezes both players even if `positionStream` emits mid-pause, and a position tick after pause does not re-trigger crossfade. `now_playing_screen.dart` `Delay -0.1s` uses `current - 100` (checked in code). Pending items listed in section 5. |
| Android physical verification (interruption focus, preload dedup, image cache) | `2950c0f`..`f38b302` (`2026-12-20`) | TECNO KJ5 verified wired/BT headphone disconnect, call, alarm, and competing app audio focus pauses (`AGENTS.md` §3); `img_cache_mb` dropped from `24.7 MB` to `5.1–9.9 MB`; `[audio.preload]` fired once (`id=2259 format=aiff`). |
| PC polish & CI Gradle cache | `f38b302` (CI #152) | Genres `mainAxisExtent: 88.0`, 1:1 `ValueNotifier` sliders (`Settings` & `NowPlaying`), `Esc` + short drag minimize, Gradle `modules-2` + `wrapper` cache green across Android/Linux/Windows. |
| Audio latency, MediaSession window, UI/RAM fixes, playlists & licenses | `2950c0f` | Eliminated double load/sync in `PlaybackController`, added ±50 `MediaItem` window + outgoing stop in `NexoAudioHandler`, offloaded Android `MediaExtractor` + cached MIME set, rebuilt `MiniPlayer` (swipe L/R/down, no `X`), fixed *For You* order + test, fixed Collaborations & Search split-artist/StateError, fixed `cacheWidth` + `errorBuilder`, instant desktop transitions, backup `DialogRoute`/`PopScope`, `clearCoverArtCache` invalidation of `ForYou`/`imageCache`, GPLv3 About/Licenses, playlist import `Err` propagation + SQL compaction + tests, scanner `excludedPaths` normalization + tests, removed dead `lib/presentation/utils/artist_splitter.dart` (retained `lib/core/utils/artist_splitter.dart`) & `lib/domain/entities/excluded_folder.dart`. `flutter analyze` 0 issues; `flutter test` 397 passed, 1 skipped. |
| Smart Scan v2 + RAM caps + startup auto-scan removal | `0060d42`, `d908a3d`, `d7b6d9e` | Android boot `pss_mb = 89.2–93.6 MB`; isolated folder-add verified in `339 ms` (2 files). |
| T7 (engine policy, Paso B, container codec gate) | `ae93832`, `d095e45`, `6a79570`, `9b4b008` | Verified on TECNO KJ5 (`[audio.capabilities] unsupported=[eac3, ac4]`, `[audio.preload]` isolation on `id=2516 format=aac`, SnackBar & auto-skip on `CHIHIRO.mp4`). |
| ADR-002: engine failure policy | `a19a54a` | Ratified in `docs/decisions/ADR_002_engine_failure_policy.md`. |
| Offline RAM/CPU telemetry (`CrashLogger` + `PerformanceMonitor`) | `22e62ab` | CI Run #141 green; live `pss_mb`/`cpu_pct` verified on TECNO KJ5. |
| Task 0.2: Restore Safety | `fca7306`, `73a91ac` (PR #4) | 309 passed, 1 skipped; Android 13 restore verified. |
| Slice B: queue-end contract (ADR-001) | `9a1f503` (PR #3) | 283 passed, 1 skipped; TECNO KJ5 verified. |
| Paso C: incremental scan (schema 18) + extended metadata & lyrics | `fcfa7af` | Verified cold scan `859.8 s` and 1-song incremental scan (`12.5 ms` parse) on TECNO KJ5. |
| Fase 0–3, T1, T2, T2.1, T3, T9 | prior history | See `git log --oneline`. |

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

Full history before consolidation remains in git (`git show 7caea9a:docs/state/CURRENT_STATE.md`, `git log --oneline`).