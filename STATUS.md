# STATUS

This is the only document that tracks what is open, closed and next.
Design lives in `ARCHITECTURE.md`. Rules live in `AGENTS.md` (governance)
and `CONVENTIONS.md` (code). Audit snapshot lives in `docs/AUDIT.md`.
History lives in git (section 8).

How to update this file: `AGENTS.md` §12.

## 1. Verification

- **Code anchor:** `310dbaf` (last commit with `flutter analyze` + `flutter test` verified; Lyrics enhancements `297874f` + UI polish fixes `310dbaf`; CI Run #201 on `3f31a53` green, covering `d76f32b` and earlier; CI for `297874f`/`310dbaf` pending push).
- **Check the anchor before relying on it:**
  `git diff --stat 310dbaf..HEAD -- lib test android pubspec.yaml`
  must print nothing for the anchor to remain valid. Run
  `flutter analyze` and `flutter test` on HEAD after changes and move the
  anchor on the next verification pass.
- **Version:** `0.0.12-beta+114` (`AGENTS.md` §9). The `+N` suffix is not
  bumped per commit.
- **Drift `schemaVersion`:** 27.
- **Toolchain:** Flutter 3.44.7, Dart 3.12.2; `archive` 3.6.1, `drift` 2.34.3,
  `sqlite3` 3.5.0. `pubspec.lock` is tracked and resolves
  `audio_metadata_reader` 1.8.0, `dbus` 0.7.14, `tray_manager` 0.5.3, and
  `window_manager` 0.5.2.
- **`flutter analyze`:** 0 issues (run on `310dbaf`, `2027-01-01`; `dart format --output=none --set-exit-if-changed lib test` 0 changed across 257 files).
- **`flutter test`:** 524 passed, 1 skipped on `310dbaf` (+1 new test in `lyrics_parser_test.dart`). Previous run: 523 passed, 1 skipped on `d76f32b`. The skipped entry is the opt-in benchmark file (`@Tags(['benchmark'])`, see `dart_test.yaml`). Neither command compiles `linux/runner`; Linux/Windows/Android CI Run #201 (`3f31a53`) passed in `9m 5s` (`nexo-android-apk = 32.1 MB`, `nexo-linux-x64 = 14.1 MB`, `nexo-windows-x64 = 23.5 MB`; `Publish GitHub Release` skipped).

## 2. Minimum reading

- Every task: `AGENTS.md`, then this file.
- Design or architecture questions: `ARCHITECTURE.md`.
- Verified codebase audit snapshot (`2026-12-25`, pre-`5c27eae`..`10fe6d6`): `docs/AUDIT.md`.
- Code changes: `CONVENTIONS.md`.
- Why a decision was made: `docs/decisions/`. ADR-001 covers the queue-end
  audio contract; ADR-002 covers engine failure policy and crossfade
  interruption rules; ADR-004 covers memory ceilings and Linux malloc tuning.

## 3. Now

Active queue, in order (remaining Phase 1 screencasts and non-blocking Phase 1C
cleanups tracked in section 5):

1. **Phase 2 — Core Player Features:**
   - **Next to pick:** **Real Equalizer DSP** (platform-native backend for Android / Linux / Windows, persistence, custom presets, pre-amp).
   - *(Completed in code & verified/pending checks: Lyrics enhancements in `297874f` + word-sync overflow fix in `310dbaf` — Linux UI verified via screenshots, remaining checks in §5; multi-selection across library & search in `d76f32b` + global `Esc` fix in `310dbaf` — CI #201 green, Linux screenshots verified, remaining checks in §5; Multi-Queue overhaul schema 27 in `3d04856` + `RenameQueueDialog` fix in `320639b` — CI #201 green, Linux core flows verified; offline listening statistics & dynamic Rewind in `ba08b54` — CI #201 green, Linux & Android TECNO KJ5 verified; fixed desktop keyboard shortcuts in `9f9f6d7` and read-only Settings list in `b017576`; Android notification controls + `onTaskRemoved` closed in `893c48d`; Linux custom D-Bus MPRIS + System Tray verified in `78c588f`; crossfade transition UI, deferred Linux `mpv` preload & interactive live curve sheet in `06fc5e3`/`9f65ca7`; Volume & ReplayGain options schema 26 in `10fe6d6`.)*

## 4. Gates and blockers

- **Release publication (`v*`): not verified.** CI artifacts are not a hosted
  release. Before tagging, bundle verbatim `LICENSE` + `OFL.txt` texts (bundled in
  `67b406e`), verify `media_kit` native FFmpeg/mpv license flags, and verify the
  published release.
- **Android 120 MB RAM ceiling (`AGENTS.md` §1):** measured on TECNO KJ5
  (`2026-12-20`): boot `pss_mb = 92.9 MB` (within ceiling); `img_cache_mb`
  dropped from `24.7 MB` to `5.1–9.9 MB` after `2950c0f`; active playback
  `pss_mb = 156.7–178.5 MB` (rapid library browsing peak `280.7 MB`, settling
  at `216–231 MB`). On `5c27eae` (`2026-12-26`), `boot pss_mb` measured
  `110.2 MB` pre-restore and `104.1 MB` post-restore. On `1b4d4c9`..`893c48d`
  (`2026-12-29`), `boot pss_mb` measured `87.6–95.6 MB` (within ceiling),
  active playback `pss_mb = 147.1–251.6 MB`. Still open: ADR-004 §5 leaves the
  Android targets undecided.
- **Desktop 250 MB RAM ceiling (`AGENTS.md` §1), Linux:** Pentium E5800,
  `300409e` CI build, two runs: PSS median `214` / `221 MiB`, max `237` /
  `239 MiB` (RSS median `261` / `265 MiB`). Default glibc measured `296 MiB`
  median. Met in PSS only, with a 5-song library (preliminary). On `5bd54a5`
  (`2026-12-29`), `boot rss_mb` measured `125.4 MB` and active playback
  `rss_mb = 255–279 MB`. See ADR-004, which counts as ratified only if its
  `Status` line says so.

## 5. Backlog (not blocking)

Organized from `docs/AUDIT.md`, the `2026-12-27` static perf review, and owner
product roadmap:

### Pending Verification & Evidence
- **Lyrics enhancements verification for `297874f` & `310dbaf` (Linux UI verified, Android/Windows/CI pending).**
  Verified on Linux (`flutter run -d linux`) via screenshots: compact cover beside
  lyrics, `Lyrics View & Text Controls` sheet (text size `S/M/L/XL`, alignment,
  romanization `Off/Subtitle/Main line`, sync offset, `Album art beside lyrics`,
  `Automatic fullscreen lyrics`). Fixed 16 px `RenderFlex` overflow on 3-line
  word-sync verses in `310dbaf` (`height: 1.25`, `runSpacing: 4`, taller
  `itemExtent`). Still pending: runtime re-check of `310dbaf` on *No Lie* long
  verse, Android `FLAG_KEEP_SCREEN_ON` (`MainActivity.kt`), real `.lrc` sample
  with `[ro:...]`/`[rom:...]` or non-Latin + Latin pair, Windows runtime check,
  30s screencast (`AGENTS.md` §6), and CI build covering `297874f`/`310dbaf`.
- **Multi-selection verification for `d76f32b` & `310dbaf` (CI #201 green, Linux screenshots verified, remaining pending).**
  Verified on Linux: `Ctrl+click`, `Shift+click`, long-press, `Select loaded`,
  batch `Play`/`Next`/`Queue`/`Playlist`, and `Remove` inside playlists. Fixed
  desktop `Esc` clearing via `HardwareKeyboard` in `310dbaf`. Still pending:
  runtime re-check of `Esc` fix on Linux/Windows, Android TECNO KJ5 long-press
  flow, and 30s screencast (`AGENTS.md` §6). *(UX enhancement noted: Musicolet/Poweramp-style
  `Select between` and `Invert selection` actions.)*
- **Multi-Queue overhaul verification for `3d04856` & `320639b` (schema 27; CI #201 green).**
  Verified on Linux: `Lock queue` protections, `No duplicates` warning,
  `Remove duplicates`, `Album straight-through`, `Duplicate queue`, swipe-to-remove
  + `Undo`, tab long-press actions + lock/name badges, and `RenameQueueDialog`
  Cancel/ESC without controller-disposal crash (`320639b`). Still pending:
  `Transition rule` per-queue override (`Global`/`Gapless`/`Crossfade`),
  `Local autoplay` live check with unqueued library songs available, Android
  TECNO KJ5 upgrade (schema 26 → 27) & runtime check, Windows runtime check,
  and 30s screencast (`AGENTS.md` §6).
- **Investigation of 2 isolated reproduction reports (TECNO KJ5):**
  1. Shuffle toggle on giant queue (+3000 tracks) restarting song at 0:00 and pausing.
  2. Skip track mid-crossfade causing playback to hang until another song is selected.
- **Verification for `ba08b54` (offline listening statistics & dynamic Rewind; CI #201 green, Linux & Android UI verified).**
  Verified on Linux and Android TECNO KJ5: `For You` Rewind strip, 7D stats banner,
  Top Tracks play counts, `Listening Statistics` Overview/History + playlist save,
  and `Rewind` touch/Eco navigation. Still pending: `History` pagination `Load more`
  (> 50 entries), `Year` calendar arrow switcher, Rewind desktop keyboard check,
  Windows runtime check, and 30s screencast (`AGENTS.md` §6).
- **Keyboard shortcuts check for `9f9f6d7` & `b017576` (Linux E5800 keys verified, CI #193/#201 green, Windows pending).**
  Linux E5800 manual checklist passed. Still pending: Windows runtime check of
  the same keys, and the Settings "Keyboard Shortcuts" list (7 rows).
- **Physical verification for `10fe6d6` (Volume & ReplayGain, schema 26).**
  Verified on Android TECNO KJ5 (`2027-01-01`). Note UX backlog: evaluate
  clarifying that in-app volume slider is internal engine scaling rather than OS
  master slider. CI #193/#201 green. Windows runtime check pending.
- **Android check for `06fc5e3` & `9f65ca7` (crossfade transition UI, live sheet).**
  Verified on Android TECNO KJ5 (`2027-01-01`) and Linux E5800; CI #190/#201 green.
  Note UX backlog: pre-transition countdown notice before fade starts.
- **Windows runtime check for `78c588f` (SMTC, Tray, `minimizeToTrayOnClose`).**
  CI #190/#201 green. Windows runtime verification remains pending.
- **Android `MediaDataManager` ENOENT cover log (`2026-12-29`, non-blocking).**
  Observed once in TECNO KJ5 `logcat` (`893c48d`). Check whether it recurs.
- **Phase 1C (`25f9a02`..`5bd54a5`) remaining verification.**
  DevTools Performance frame timings (`UI ms` vs `Raster ms`) and Windows
  build/runtime check remain open.
- **Phase 1B (`657a44f`) remaining verification.**
  Pending: speed-scaled crossfade, `LyricsParser` edge files, `AddToPlaylistDialog`
  error feedback, `MarqueeText`, live `imageCache` cap check, and 30s screencast.
- **Phase 1A (`5c27eae`) remaining evidence.** 30s screencast & cap play-log check.
- **T5 / *For You* threshold sliders / pluralization device verification.**
  Passed on `f904824`; 30s screencast remains pending.
- **Memory evidence gaps (ADR-004 §4).** Large library, browsing peaks, idle with UI visible,
  crossfade transitions, Windows, and Android targets.
- **N1 / T2 / Fase 1b device screencasts.** Pending 30s screencasts.
- **T7 platform format-decode audit.** Standalone AC4 containers and full cross-platform matrix.
- **TECNO KJ5 `scan_profile` & E5800 GT 610 raster profile.** Measure real scan bottleneck.
- **T4.** No reliable source or Git evidence recovered. Evidence gap.

### Phase 1C — Remaining Non-Blocking Hygiene
- **Surface failed-scan count in UI (SnackBar/summary).** (`d4460e6` logs via `CrashLogger` only.)
- **Remaining audit cleanups from `docs/AUDIT.md`:** full-catalog artist/album
  counts in `SearchScreen`, and routing remaining presentation files through `UseCase`s.
- **Linux Alt-Tab `Com exam...` label (`APPLICATION_ID`), Wayland/`.desktop`, & 30s screencast.**
- **Linux exit freeze / `SIGSEGV` in NVIDIA 390.157 EGL teardown.**
- **Process / CLI hygiene & Drift test warnings:** upgrade Node 20 GitHub Actions
  (`checkout@v4`, `cache@v4`, `upload-artifact@v4`, `download-artifact@v4` noted in CI #201
  annotations) and silence/fix multiple `AppDatabase` warnings in repository tests.

### Phase 2 — Core Player Features (feasible on target hardware)
- **Real Equalizer DSP:** platform-native backend (Android / Linux / Windows), persistence,
  custom presets, pre-amp.
- **Multi-selection polish:** optional `Select between` and `Invert selection` actions
  (Musicolet/Poweramp style).
- **Listening statistics follow-ups (100% offline):** optional listening calendar grid,
  yearly milestone cards, and real `listened_ms` tracking without pauses/seeks.
- **Controls & headphones:** configurable keyboard shortcuts, auto-play on headphones/car
  connect (`off`/`reconnect`/`always`), pause when muted, shuffle library when empty.

### Phase 3 — Design System, UI/UX Redesign & Personalization
- **Centralize `NexoTokens` + `ThemeExtension`:** replace hardcoded radii, shadows, and durations.
- **Full UI/UX redesign & fluid lightweight animations (no `BackdropFilter`):** Backup Create/Creating/Restoring,
  *Settings*, *For You*, *Now Playing*, *Mini-Player*, *Song Info*, *AlphabeticalScrollView*,
  and detail screens for *Albums*, *Artists*, *Folders*, *Genres*, *Playlists*.
- **Customization & data-driven themes:** color palettes, AMOLED black, dynamic color, interface size,
  hide status bar, additional fonts, importable/exportable JSON-only themes.

### Phase 4 — R&D / Native / Hardware-Heavy (measure before committing)
- **Native metadata / audio analyzer (Rust or C/C++):** evaluate only after reading TECNO KJ5
  `scan_profile` numbers. Covers T9.1 (ReplayGain for MP3/M4A/WAV/AIFF) and optional offline song analysis.
- **Audio output R&D:** spatial audio, real skip silence, USB-DAC / Hi-Res exclusive output.
- **Heavy media / optional assets:** animated artwork & track artwork folder, music haptics,
  full offline CJK romanization dictionaries.
- **T6 / T8 / Engine refactor.** Carried over from prior history.

## 6. Closed

| Milestone | Commit or PR | Evidence |
|---|---|---|
| Phase 2: Lyrics enhancements & multi-selection desktop fixes | `297874f`, `310dbaf` (`2027-01-01`) | Added Android native `FLAG_KEEP_SCREEN_ON` channel (`MainActivity.kt` + `ScreenWakeService`, zero new dependencies), live `_LyricsControlsSheet` in `NowPlayingScreen` (text size, alignment, word highlight, blur, sync offset, keep-screen-on, cover beside lyrics, auto-fullscreen, romanization mode), compact cover beside lyrics on wide layouts, automatic fullscreen lyrics toggle, lightweight `[ro:...]`/`[rom:...]` + same-timestamp non-Latin/Latin romanization parsing in `LyricLine`/`LyricsParser` (`lyrics_parser_test.dart`); fixed global `Esc` clear via `HardwareKeyboard` in `MultiSelectionShortcuts` and fixed 16 px `RenderFlex` overflow on 3-line word-sync verses (`height: 1.25`, `runSpacing: 4`, taller `itemExtent`) in `310dbaf`. `dart format --output=none --set-exit-if-changed lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 524 passed, 1 skipped. Linux UI verified via screenshots; remaining checks in section 5. |
| Phase 2: multi-selection (`Ctrl`/`Shift`, long-press, batch actions; CI #201) | `d76f32b` (`2027-01-01`) | Added `SongSelectionController` (O(1) insertion-ordered selection map, long-press toggle, desktop `Ctrl`/`Cmd` toggle, `Shift` inclusive range across loaded items), `MultiSelectionBar` & `MultiSelectionShortcuts` (`Esc` clear, `Select all`/`Select loaded`, batch `Play`, `Next`, `Queue`, `Add to Playlist`, and `Remove` in playlists), `PlaybackController.addSongsNext`/`addSongsLast` single-transaction batch ops respecting queue locks & `allowDuplicates`, `PlaylistController.addSongs`/`removeSongsAtPositions`, batch `AddToPlaylistDialog`, and integration across `SongsScreen`, `AlbumDetailScreen`, `ArtistDetailScreen`, `FolderDetailScreen`, `GenreDetailScreen`, `PlaylistDetailScreen`, and `SearchScreen`. `dart format --output=none --set-exit-if-changed lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 523 passed, 1 skipped (+6 tests). CI Run #201 (`3f31a53`, `9m 5s`) green across Android (`32.1 MB`), Linux (`14.1 MB`), and Windows (`23.5 MB`). Linux UI verified via screenshots; remaining checks in section 5. |
| Phase 2: Multi-Queue overhaul (rules, locking, duplicates, local autoplay; schema 27) & rename dialog fix | `3d04856`, `320639b` (`2027-01-01`) | Added Drift schema 27 (`migration_v26_to_v27_test.dart`) adding per-queue `name`, `is_locked`, `allow_duplicates`, `album_straight_through`, `autoplay_enabled`, and `transition_rule` to `playback_queues`; added `QueueTransitionRuleConverter`, `DuplicateQueueUseCase`, per-queue lock/duplicate guards across domain entities, mappers, and repository; wired local library autoplay on queue finish via `PlaybackQueueCallbacks`; updated `QueueScreen` and `QueueTabStrip`; fixed `TextEditingController` disposal race on Cancel/ESC in `RenameQueueDialog` (`320639b`, `rename_queue_dialog_test.dart`). `dart format --output=none --set-exit-if-changed lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 517 passed, 1 skipped. CI #201 green. Verified live on Linux. Remaining checks in section 5. |
| Phase 2: offline listening statistics & dynamic Rewind | `ba08b54` (`2026-12-31`) | Added pure-Dart `listening_stats.dart`, SQL-aggregated & paginated queries in `UserMetricsRepositoryImpl` (schema-22 indexes, `is_missing = 0`, `artist_splitter`), `UseCase`s in `listening_stats_usecases.dart`, Riverpod providers in `listening_stats_providers.dart`, `ListeningStatisticsScreen`, `ListeningRewindScreen`, and `ForYouScreen` integration. `dart format --output=none --set-exit-if-changed lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 505 passed, 1 skipped (+14 tests). CI #201 green. Verified on Linux via 6 screenshots and on Android TECNO KJ5 (`2027-01-01`). Remaining checks in section 5. |
| Phase 2: fixed desktop keyboard shortcuts & read-only Settings list | `9f9f6d7`, `b017576` (`2026-12-31`) | Space play/pause; `←`/`→` seek 5 s; `Ctrl+←`/`→` previous/next; `Ctrl+↑`/`↓` volume 5 % / 1 %. Shared `desktopShortcutBindings` list in Settings → Keyboard Shortcuts. `flutter analyze` 0 issues; `flutter test` 491 passed, 1 skipped. Linux verified. CI #193/#201 green. Windows check pending in section 5. |
| Phase 2: Volume & ReplayGain options (schema 26) | `10fe6d6` (`2026-12-31`) | Added `ReplayGainConfig`, `ReplayGainModeConverter`, `PlaybackSettings` volume fields, Drift schema 26 (`migration_v25_to_v26_test.dart`), live application in `NexoAudioHandler`, and `Settings → Audio Engine` UI. `flutter analyze` 0 issues; `flutter test` 482 passed, 1 skipped. Verified on TECNO KJ5 (`2027-01-01`). CI #193/#201 green. Windows check pending in section 5. |
| Phase 2: interactive live crossfade curve sheet on *Now Playing* (CI #190) | `9f65ca7` (`2026-12-31`) | Added `progress` & `remainingDuration` to `PlaybackTransitionState`, `.select(...)` optimizations, and `_LiveCrossfadeSheet`. CI #190/#201 green. Verified on Linux E5800 and Android TECNO KJ5. |
| Phase 2: crossfade transition feedback UI & deferred Linux `mpv` preload | `06fc5e3` (`2026-12-30`) | Added `PlaybackTransitionState`, transition pill & Mini-Player subtitle, deferred Linux `_playerB` preload. `flutter test` 476 passed, 1 skipped. CI #190/#201 green. Verified on Linux E5800 and Android TECNO KJ5. |
| Phase 2: Linux custom D-Bus MPRIS (`NexoMprisService`), System Tray & `minimizeToTrayOnClose` (schema 25) | `78c588f` (`2026-12-30`) | Pure-Dart `NexoMprisService` over `dbus`, `DesktopTrayService`, schema 25 `minimize_to_tray_on_close`. `flutter test` 473 passed, 1 skipped. CI #190/#201 green. Linux verified. Windows check pending in section 5. |
| Phase 2: Linux MPRIS baseline & Windows SMTC wiring (CI #183) | `a599d08` (`2026-12-29`) | Added `audio_service_win` + desktop `AudioService` fallback. CI #183 green. Linux verified. Windows SMTC check in section 5. |
| Phase 2: Android configurable notification controls & `onTaskRemoved` (schema 24) | `1b4d4c9`, `2335057`, `893c48d` (`2026-12-29`) | 2-slot `NotificationAction` pickers, `keep.xml`, `stopWithTask="false"`, `vsync`-free Like/Dislike sync. Verified on TECNO KJ5. |
| Audio startup preload off critical path & `[audio.latency]` telemetry | `5bd54a5` (`2026-12-29`) | Deferred `_preloadInactiveSlot`, non-blocking pause/switch position saves. `flutter test` 459 passed, 1 skipped. |
| Phase 1C final hygiene & whitespace `sectionKey` fix | `9ad51ae` (`2026-12-28`) | Shared `computeSectionKey`, transactional `deleteQueue`, error propagation, `SearchScreen` `⋮`, `setup-java@v5`. |
| Phase 1C regression tests (`25f9a02` + `e3fc3a9` coverage) | `677ce2b` (`2026-12-27`) | Coalescing, prefix boundary, `resume()` failure, uppercase `.LRC`, `getDailyMix` filtering. |
| Phase 1C core cleanups, tonal `SoftCard`, blur toggle restoration & Windows `"Nexo"` metadata | `e3fc3a9` (`2026-12-27`) | Tonal `SoftCard`, desktop blur toggle, uppercase sidecars, `SelectableText` Song Info, Windows `"Nexo"` metadata. |
| Phase 1C desktop/GT 610 fluidity & async `CrashLogger` batch | `25f9a02` (`2026-12-27`) | Async `CrashLogger`, on-demand tabs in `HomeShell`, 350 ms `_coalesceStream` debouncing. |
| Phase 1B code, tests & CI #173: crossfade, `QueueSummary`, `playback_history` indexes (schema 22), lyrics, scanner, playlists & search virtualization | `657a44f` (`2026-12-26`, CI `2026-12-27`) | Schema 22 indexes, `QueueSummary`, `Isolate.run` lyrics, `PlaylistsScreen` Undo/Delete, virtualized `SearchScreen`. |
| Phase 1A code & tests: Backup/Restore offload, progress/`STORE`, and `0–300 s` cap (schema 21) | `5c27eae` (`2026-12-26`) | Restore isolate offload, `BackupProgress`, `STORE` for covers, schema 21 `0–300 s` cap. |
| Configurable *For You* play-threshold sliders (schema 20) & pluralization polish | `5ccede2`, `f904824` (`2026-12-24`) | Schema 20 sliders, pure `PlayLogTracker`, singular/plural labels. |
| Orphan song policy (`is_missing = 1` soft-delete) | `298afb7` (`2026-12-24`) | Soft-delete on `refresh()` preserving `SongId`. |
| T5: SQL query & pagination for `multiArtistSongsProvider` and `genreSongsProvider` | `ec59ce4` (`2026-12-24`) | Exact SQL genre/multi-artist pagination + 50-row / 4-page LRU. |
| CI release gates & license bundling | `89c0b91`..`2e2e024` (`2026-12-23`) | Bundled `LICENSE`/`OFL.txt`, CI format + arm64 `.so` gates. |
| Linux runner icon & "Nexo" window title | `f72b0a2` (`2026-12-23`) | Verified on X11. |
| Linux desktop memory: glibc malloc tuning + ADR-004 | `300409e`, `46e9827` | PSS median `296` → `214`/`221 MiB`. |
| Scan failed-file counting & safe CrashLogger logging | `d4460e6` (`2026-12-20`) | Counted scan errors without sensitive paths. |
| Crossfade pause re-trigger fix + lyrics `-0.1s` offset check | `5a11e6b`, `a889d8a` (`2026-12-20`) | Freeze both players on pause mid-crossfade. |
| Android physical verification (interruption focus, preload dedup, image cache) | `2950c0f`..`f38b302` (`2026-12-20`) | TECNO KJ5 verified focus & `img_cache_mb` drop. |
| PC polish & CI Gradle cache | `f38b302` (CI #152) | Genres extent, 1:1 sliders, `Esc` minimize, Gradle cache. |
| Audio latency, MediaSession window, UI/RAM fixes, playlists & licenses | `2950c0f` | ±50 MediaItem window, `MiniPlayer` swipe, `cacheWidth`, GPLv3 licenses. |
| Smart Scan v2 + RAM caps + startup auto-scan removal | `0060d42`, `d908a3d`, `d7b6d9e` | Android boot `pss_mb = 89.2–93.6 MB`. |
| T7 (engine policy, Paso B, container codec gate) | `ae93832`, `d095e45`, `6a79570`, `9b4b008` | Verified on TECNO KJ5. |
| ADR-002: engine failure policy | `a19a54a` | Ratified in `docs/decisions/ADR_002_engine_failure_policy.md`. |
| Offline RAM/CPU telemetry (`CrashLogger` + `PerformanceMonitor`) | `22e62ab` | Live `pss_mb`/`cpu_pct` verified on TECNO KJ5. |
| Task 0.2: Restore Safety | `fca7306`, `73a91ac` (PR #4) | Android 13 restore verified. |
| Slice B: queue-end contract (ADR-001) | `9a1f503` (PR #3) | TECNO KJ5 verified. |
| Paso C: incremental scan (schema 18) + extended metadata & lyrics | `fcfa7af` | Incremental scan verified on TECNO KJ5. |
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