# STATUS

This is the only document that tracks what is open, closed and next.
Design lives in `ARCHITECTURE.md`. Rules live in `AGENTS.md` (governance)
and `CONVENTIONS.md` (code). History lives in git (section 8).

How to update this file: `AGENTS.md` §12.

## 1. Verification

- **Code anchor:** `f904824` (last commit with `flutter analyze` + `flutter test` recorded).
- **Check the anchor before relying on it:**
  `git diff --stat f904824..HEAD -- lib test android pubspec.yaml`
  must print nothing for the anchor to remain valid. Run
  `flutter analyze` and `flutter test` on HEAD after changes and move the
  anchor on the next verification pass.
- **Version:** `0.0.12-beta+114` (`AGENTS.md` §9). The `+N` suffix is not
  bumped per commit.
- **Drift `schemaVersion`:** 20.
- **Toolchain:** Flutter 3.44.7, Dart 3.12.2; `archive` 3.6.1, `drift` 2.34.3,
  `sqlite3` 3.5.0. `pubspec.lock` is tracked and resolves
  `audio_metadata_reader` 1.8.0.
- **`flutter analyze`:** 0 issues (run on `f904824`, `2026-12-24`).
- **`flutter test`:** 428 passed, 1 skipped (run on `f904824`). The skipped
  entry is the opt-in benchmark file (`@Tags(['benchmark'])`, see
  `dart_test.yaml`). Neither command compiles `linux/runner`; that code is
  covered by the CI build and the measurements in ADR-004.

## 2. Minimum reading

- Every task: `AGENTS.md`, then this file.
- Design or architecture questions: `ARCHITECTURE.md`.
- Code changes: `CONVENTIONS.md`.
- Why a decision was made: `docs/decisions/`. ADR-001 covers the queue-end
  audio contract; ADR-002 covers engine failure policy and crossfade
  interruption rules; ADR-004 covers memory ceilings and Linux malloc tuning.

## 3. Now

Active queue, in order:

- None currently queued. Next candidates from section 5: physical-device UI verification / screencasts for recent changes (`T5`, `is_missing`, *For You* sliders) or prioritizing items from the backlog.

## 4. Gates and blockers

- **Release publication (`v*`): not verified.** CI artifacts are not a hosted
  release. Before tagging, bundle verbatim `LICENSE` + `OFL.txt` texts (bundled in
  `67b406e`), verify `media_kit` native FFmpeg/mpv license flags, and verify the
  published release.
- **Android 120 MB RAM ceiling (`AGENTS.md` §1):** measured on TECNO KJ5
  (`2026-12-20`): boot `pss_mb = 92.9 MB` (within ceiling); `img_cache_mb`
  dropped from `24.7 MB` to `5.1–9.9 MB` after `2950c0f`; active playback
  `pss_mb = 156.7–178.5 MB` (rapid library browsing peak `280.7 MB`, settling
  at `216–231 MB`). Still open: ADR-004 §5 leaves the Android targets
  undecided. The `boot` sample is taken before `runApp()`.
- **Desktop 250 MB RAM ceiling (`AGENTS.md` §1), Linux:** Pentium E5800,
  `300409e` CI build, two runs: PSS median `214` / `221 MiB`, max `237` /
  `239 MiB` (RSS median `261` / `265 MiB`). Default glibc measured `296 MiB`
  median. Met in PSS only, with a 5-song library (preliminary). See ADR-004,
  which counts as ratified only if its `Status` line says so.

## 5. Backlog (not blocking)

- **T5 / *For You* threshold sliders / pluralization device verification.**
  Implementation and unit/SQL/migration tests passed on `f904824`; manual UI
  screencast (30s) and physical-device check (Settings `1%–100%` & `0–15 min`
  cap sliders, live *For You* play recording, paginated Artist/Genre detail
  scroll, and `refresh()` hiding deleted/moved tracks) remain pending
  (`AGENTS.md` §6, §10).
- **Extended offline play history & periodic Recap/Wrapped.** Expand local
  playback statistics beyond *For You* (full listening history browser and
  100% offline periodic Recap/Wrapped summaries backed by `playback_history`
  and `PlayLogTracker`).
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
- **Crossfade resume (code reading, no test).** `_startCrossfade` keeps the
  frozen progress, so a resume fades only the remaining fraction of the full
  duration. It can outlast the outgoing track only if the crossfade started
  with much less than that duration left (e.g. after a seek).
- **Stale crossfade progress (code reading, no test).** `_crossfadeProgress`
  stays at `1.0` after a completed crossfade. A pause before the first tick of
  the next one would make `play()` complete it at once. Needs a failing test,
  then a fix in `_startCrossfade`.
- **Memory evidence gaps (ADR-004 §4).** Large library, browsing peaks, idle
  with UI visible, crossfade transitions, Windows, and Android targets.
- **Linux Alt-Tab `Com exam...` label (`APPLICATION_ID`), Wayland/`.desktop`, & 30s screencast.**
  `f72b0a2` was verified on X11 with static screenshots, while `APPLICATION_ID`
  remains `"com.example.nexo"` (shown as `Com exam...` in Alt-Tab `WM_CLASS`).
  Check `path_provider_linux` storage-path impact before changing
  `APPLICATION_ID`, add a `.desktop` entry, test on Wayland, and record a 30s
  screencast (`AGENTS.md` §6).
- **Linux exit freeze / `SIGSEGV` in NVIDIA 390.157 EGL teardown.** Closing the
  window on X11 froze and segfaulted inside `libnvidia-eglcore.so.390.157` /
  `libEGL_nvidia.so.0` (`gdb` backtrace; zero frames in `my_application.cc`).
  Also observed non-blocking MPV stderr logs (`subs-fallback` property not
  found, `lavf: No cache data directory supplied`).
- **Desktop media controls / notifications (MPRIS on Linux, SMTC on Windows).**
  `AudioService.init` only wraps Android/iOS; evaluate dependency per
  `AGENTS.md` §7.
- **N1 / T2 / Fase 1b device screencasts.** Pending 30-second screencasts
  (`AGENTS.md` §6, §10).
- **T7 platform format-decode audit.** Standalone AC4 containers and full
  cross-platform matrix pending device pass (`CHIHIRO.mp4` and `id=2259 format=aiff`
  verified on TECNO KJ5).
- **Genres / Artist UX polish.** `maxLines: 2` / `Tooltip` for long genres, hide
  `AlphabeticalScrollView` rail on non-scrollable lists, side-by-side desktop
  header for Artist/Album details, and custom About/UI redesign.
- **Regression test for `watchSongsByFolder` prefix boundary** (`/music/Pop` vs
  `/music/Pop Rock/`) in `test/data/repositories/song_repository_impl_test.dart`.
- **Process / CLI hygiene:** amend `AGENTS.md` §5 & `CONVENTIONS.md` if
  allowing targeted tool diffs, verify `repomix` ignores `*.g.dart` / `pubspec.lock`,
  and check `setup-java` v5 / Node 24 CI warnings.
- **Real Equalizer DSP / T6 / T8 / T9.1 / Engine refactor / Drift test warnings.**
  Carried over as non-blocking backlog items. The `flutter test` output on
  `f904824` still prints the Drift "multiple `AppDatabase` instances" warning
  in `song_repository_impl_test.dart`, `song_repository_selective_upsert_test.dart`
  and `backup_repository_impl_test.dart`.
- **T4.** No reliable source or Git evidence recovered. Evidence gap.

## 6. Closed

| Milestone | Commit or PR | Evidence |
|---|---|---|
| Configurable *For You* play-threshold sliders (schema 20) & pluralization polish | `5ccede2`, `f904824` (`2026-12-24`) | Replaced dropdown with configurable percentage slider (`1%–100%` in 5% steps, default `25%`, `100%` = completion) and long-track minute-cap slider (`0–15 min`, default `4 min`, `0` = no cap) backed by Drift schema 20 (`migration_v19_to_v20_test.dart` + v14–v19 migration/backup updates), pure `PlayLogTracker` (`play_log_tracker_test.dart`, ignores seek jumps, counts `<30s` on completion), and singular/plural labels (`song`/`album`/`collab`) in `ArtistsScreen`, `AlbumsScreen`, and `QueueScreen`. `dart format` 0 changed; `flutter analyze` 0 issues; `flutter test` 428 passed, 1 skipped. Device UI verification pending in section 5. |
| Orphan song policy (`is_missing = 1` soft-delete) | `298afb7` (`2026-12-24`) | `SongRepositoryImpl.refresh()` marks deleted, renamed, moved, excluded, and removed-folder paths as `is_missing = 1` without hard-deleting (`indexDirectories` subset scans leave other indexed folders untouched; restoring original path clears `is_missing` and preserves `SongId`), all catalog/grouped/search queries filter `is_missing = 0`, docstrings aligned in `song_id.dart` and `songs_table.dart`, and `FakeSongRepository` + `song_repository_orphan_policy_test.dart` added. `dart format` 0 changed; `flutter analyze` 0 issues; `flutter test` 416 passed, 1 skipped. |
| T5: SQL query & pagination for `multiArtistSongsProvider` and `genreSongsProvider` | `ec59ce4` (`2026-12-24`) | Replaced full-library Dart filtering with exact SQL `INSTR(char(31)...)` genre pagination and FTS5 prefilter + `artist_splitter` multi-artist pagination (`MultiArtistRole`: `all`, `main`, `collaboration`) via `UseCase`s and 50-row / 4-page LRU `AutoDisposeFamilyNotifier`s (`grouped_library_providers.dart`), plus `song_repository_group_queries_test.dart` and `grouped_library_providers_test.dart`. `dart format` 0 changed; `flutter analyze` 0 issues; `flutter test` 414 passed, 1 skipped. |
| CI release gates & license bundling | `89c0b91`..`2e2e024` (`2026-12-23`) | CI Run #162 green across Android/Linux/Windows. Removed unused `share_plus` (`89c0b91`). Formatted 42 files with `dart format` (`a6e3fc0`). Bundled verbatim GPLv3 `LICENSE` and Outfit `assets/fonts/OFL.txt` loaded via `rootBundle` in `settings_screen.dart` (`67b406e`). Added CI `dart format --output=none --set-exit-if-changed` and arm64-v8a 64-bit `.so` check (`c66d67f`). Aligned worker isolate delay to 10 ms in `AGENTS.md` §1 (`2e2e024`). `flutter analyze` 0 issues and `flutter test` 405 passed, 1 skipped. |
| Linux runner icon & "Nexo" window title | `f72b0a2` (`2026-12-23`) | Local `flutter build linux --release` and CI `Build Linux Binary` (`ubuntu-22.04`, `x86-64-v1` + GLib symbol check, `./data/nexo.png` in `nexo-linux-x64.tar.gz`) green. Verified on X11 (`SESSION=x11`, `data/nexo.png` `164K`, zero icon warnings): titlebar, taskbar, and Alt-Tab show `"Nexo"` and the app icon. Pending Wayland/`.desktop`/`APPLICATION_ID` (`Com exam...`), NVIDIA 390.157 exit `SIGSEGV`, and 30s screencast noted in section 5. |
| Linux desktop memory: glibc malloc tuning + ADR-004 | `300409e`, `46e9827` | E5800 `smaps_rollup`: PSS median `296` → `214`/`221 MiB`; owner reported normal playback. `flutter analyze` 0 issues and `flutter test` 405 passed, 1 skipped on `46e9827`. |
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