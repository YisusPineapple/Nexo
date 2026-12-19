# STATUS

This is the only document that tracks what is open, closed and next.
Design lives in `ARCHITECTURE.md`. Rules live in `AGENTS.md` (governance)
and `CONVENTIONS.md` (code). History lives in git (section 8).

How to update this file: `AGENTS.md` §12.

## 1. Verification

- **Code anchor:** `2950c0f` (last verified & pushed commit before PC polish fixes).
- **Check the anchor before relying on it:**
  `git diff --stat 2950c0f..HEAD -- lib test android pubspec.yaml`
  must print nothing for the anchor to remain valid. Run
  `flutter analyze` and `flutter test` on HEAD after changes and move the
  anchor on the next verification pass.
- **Version:** `0.0.12-beta+114` (`AGENTS.md` §9). The `+N` suffix is not
  bumped per commit.
- **Drift `schemaVersion`:** 18.
- **Toolchain:** Flutter 3.44.7, Dart 3.12.2; `archive` 3.6.1, `drift` 2.34.3,
  `sqlite3` 3.5.0. `pubspec.lock` is tracked and resolves
  `audio_metadata_reader` 1.8.0.
- **`flutter analyze`:** 0 issues (verified on `2950c0f`).
- **`flutter test`:** 397 passed, 1 skipped (verified on `2950c0f`). The
  skipped entry is the opt-in benchmark file (`@Tags(['benchmark'])`, see
  `dart_test.yaml`).

## 2. Minimum reading

- Every task: `AGENTS.md`, then this file.
- Design or architecture questions: `ARCHITECTURE.md`.
- Code changes: `CONVENTIONS.md`.
- Why a decision was made: `docs/decisions/`. ADR-001 covers the queue-end
  audio contract; ADR-002 covers engine failure policy and crossfade
  interruption rules.

## 3. Now

Active queue, in order:

1. **Full physical verification pass after `2950c0f` + PC polish commit:**
   - **TECNO KJ5 (Android 13):** playback tap latency (double-load fix),
     `pss_mb` during scroll/playback with real `cacheWidth` + `errorBuilder`,
     `MiniPlayer` swipe left/right/down (no `X`), `Clear Cover Art Cache`
     clearing *For You*, headphone disconnect / call interruption during
     crossfade, and 30 s screencasts (N1, Fase 1b, T2).
   - **Pentium E5800 (Linux):** Genres card layout, 1:1 smooth sliders
     (Settings & Now Playing), `Minimize (Esc)` UX, instant desktop navigation,
     and memory breakdown (`cat /proc/$(pidof nexo)/smaps_rollup` /
     `pmap -x $(pidof nexo)` during playback).
2. **Next backlog items after device pass:**
   - Linux runner icon & `"Nexo"` window title (`linux/runner/my_application.cc`,
     `linux/CMakeLists.txt`).
   - `audio_session` unified interruption handling (`AGENTS.md §3`).
   - Orphan / removed-folder reconciliation policy (`is_missing = 1` vs delete).
   - `T5` (SQL pagination for `multiArtistSongsProvider` and
     `genreSongsProvider`) and Desktop MPRIS/SMTC media controls.

## 4. Gates and blockers

- **Release publication (`v*`): not verified.** CI artifacts are not a hosted
  release. Before tagging, run the 64-bit check on `lib/arm64-v8a/*.so`
  (`AGENTS.md` §7), bundle verbatim `LICENSE` + `OFL.txt` texts, verify
  `media_kit` native FFmpeg/mpv license flags, and verify the published release.
- **Android 120 MB RAM ceiling (`AGENTS.md` §1):** measured on TECNO KJ5 prior
  to `2950c0f`: boot `pss_mb = 89.2–93.6 MB` (within ceiling); active playback
  and T2 scroll reached `160.8–248.8 MB` (`img_cache_mb = 24.7 MB` with 72
  oversized thumbnails). Re-measure after `2950c0f` `cacheWidth` fixes.
- **Desktop 250 MB RAM ceiling (`AGENTS.md` §1):** Pentium E5800 prior to
  `2950c0f` booted at `132.1–139.0 MB` RSS (`5`-song test library); active
  playback sat at `281.8–370.8 MB` (`img_cache_mb = 0.7 MB`) and spiked to
  `410.5 MB` when browsing Albums/Artists/Now Playing. Requires `smaps_rollup`
  / `pmap` profiling to isolate `libmpv` × 2 vs GL driver / Dart heap.

## 5. Backlog (not blocking)

- **Linux window icon & lowercase `"nexo"` title.** Taskbar and Alt-Tab show
  generic icon and `"nexo"`; requires inspecting `linux/runner/my_application.cc`
  and `linux/CMakeLists.txt`.
- **Desktop media controls / notifications (MPRIS on Linux, SMTC on Windows).**
  `AudioService.init` only wraps Android/iOS; evaluate dependency per
  `AGENTS.md` §7.
- **Unified `audio_session` handling (`AGENTS.md` §3).** Explicitly handle
  `AUDIOFOCUS_LOSS`, `AUDIOFOCUS_LOSS_TRANSIENT`, and
  `ACTION_AUDIO_BECOMING_NOISY` inside `NexoAudioHandler` and freeze
  `_crossfadeTimer` on interruption.
- **N1 / T2 / Fase 1b device screencasts.** Pending 30-second screencasts
  (`AGENTS.md` §6, §10).
- **T7 platform format-decode audit.** Standalone AC4 containers and full
  cross-platform matrix pending device pass (`CHIHIRO.mp4` verified on KJ5).
- **T5.** SQL query + pagination for `multiArtistSongsProvider` and
  `genreSongsProvider` (detail screens already migrated to
  `SliverFixedExtentList` / `itemExtent: 72.0` in `2950c0f`).
- **Regression test for `watchSongsByFolder` prefix boundary.** Add unit test
  in `test/data/repositories/song_repository_impl_test.dart` for `/music/Pop`
  vs `/music/Pop Rock/`.
- **Remove unused `share_plus` dependency** from `pubspec.yaml` + `pubspec.lock`.
- **Bundle full verbatim license texts** (`LICENSE` GPLv3 and Outfit `OFL.txt`)
  inside `assets/licenses/` or release archives.
- **Renamed, moved, deleted, and removed-folder songs.** Confirm policy
  (`is_missing = 1` + filtering vs transactional delete) and align docstrings
  in `song_id.dart` and `songs_table.dart`.
- **Sync `ARCHITECTURE.md` §2.1, §2.3, §2.6.** Update stale notes on preload
  isolation, `HandlePlaybackErrorUseCase` wiring, and `albumArtist` extraction.
- **UI visual redesign + real Equalizer DSP.** Replace generic Material 3 look
  and wire `EqualizerScreen` (currently marked `UI preview`) to real audio DSP.
- **T6 / T8 / T9.1 / Engine refactor / CI maintenance / Drift test warnings.**
  Carried over as non-blocking backlog items.
- **T4.** No reliable source or Git evidence recovered. Evidence gap.

## 6. Closed

| Milestone | Commit or PR | Evidence |
|---|---|---|
| Audio latency, MediaSession window, UI/RAM fixes, playlists & licenses | `2950c0f` | Eliminated double load/sync in `PlaybackController`, added ±50 `MediaItem` window + outgoing stop in `NexoAudioHandler`, offloaded Android `MediaExtractor` + cached MIME set, rebuilt `MiniPlayer` (swipe L/R/down, no `X`), fixed *For You* order + test, fixed Collaborations & Search split-artist/StateError, fixed `cacheWidth` + `errorBuilder`, instant desktop transitions, backup `DialogRoute`/`PopScope`, `clearCoverArtCache` invalidation of `ForYou`/`imageCache`, GPLv3 About/Licenses, playlist import `Err` propagation + SQL compaction + tests, scanner `excludedPaths` normalization + tests, removed dead `artist_splitter.dart` & `excluded_folder.dart`. `flutter analyze` 0 issues; `flutter test` 397 passed, 1 skipped. |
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