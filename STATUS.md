# STATUS

This is the only document that tracks what is open, closed and next.
Design lives in `ARCHITECTURE.md`. Rules live in `AGENTS.md` (governance)
and `CONVENTIONS.md` (code). Audit snapshot lives in `docs/AUDIT.md`.
History lives in git (section 8).

How to update this file: `AGENTS.md` §12.

## 1. Verification

- **Code anchor:** `ba08b54` (last commit with `flutter analyze` + `flutter test` verified; pushed to `main`, CI run pending).
- **Check the anchor before relying on it:**
  `git diff --stat ba08b54..HEAD -- lib test android pubspec.yaml`
  must print nothing for the anchor to remain valid. Run
  `flutter analyze` and `flutter test` on HEAD after changes and move the
  anchor on the next verification pass.
- **Version:** `0.0.12-beta+114` (`AGENTS.md` §9). The `+N` suffix is not
  bumped per commit.
- **Drift `schemaVersion`:** 26.
- **Toolchain:** Flutter 3.44.7, Dart 3.12.2; `archive` 3.6.1, `drift` 2.34.3,
  `sqlite3` 3.5.0. `pubspec.lock` is tracked and resolves
  `audio_metadata_reader` 1.8.0, `dbus` 0.7.14, `tray_manager` 0.5.3, and
  `window_manager` 0.5.2.
- **`flutter analyze`:** 0 issues (run on `ba08b54`; `dart format --output=none --set-exit-if-changed lib test` 0 changed across 248 files).
- **`flutter test`:** 505 passed, 1 skipped on `ba08b54` (+14 new tests across `user_metrics_repository_impl_test.dart`, `listening_stats_usecases_test.dart`, and `listening_stats_providers_test.dart`). Previous run: 491 passed, 1 skipped on `b017576`. The skipped entry is the opt-in benchmark file (`@Tags(['benchmark'])`, see `dart_test.yaml`). Neither command compiles `linux/runner`; Linux/Windows/Android CI Run #193 (`597d676`) passed in `7m 38s` (`Publish GitHub Release` skipped).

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
   - **Next to pick:** real Multi-Queue overhaul, multi-selection, real
     Equalizer DSP, or lyrics enhancements.
   - *(Completed in code & verified/pending checks: offline listening
     statistics & dynamic Rewind in `ba08b54` — Linux UI verified via
     screenshots, Android/Windows/CI/screencast checks in §5; fixed desktop
     keyboard shortcuts in `9f9f6d7` and read-only Settings list in `b017576`
     (configurable shortcuts remain in §5); Android notification controls
     + `onTaskRemoved` closed in `893c48d`; Linux custom D-Bus MPRIS + System
     Tray verified in `78c588f`; crossfade transition UI, deferred Linux `mpv`
     preload & interactive live curve sheet in `06fc5e3`/`9f65ca7` — CI #190
     green; Volume & ReplayGain options schema 26 in `10fe6d6` — CI #193
     green, physical check pending in section 5.)*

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
- **Verification for `ba08b54` (offline listening statistics & dynamic Rewind; Linux UI verified, CI/Android/Windows pending).**
  Verified via Linux debug screenshots: `For You` Rewind strip (`4W`/`3M`/`6M`),
  7D stats banner, and play counts on Top Tracks; `Listening Statistics`
  Overview (`7D` `+4%`, ratios, streak, daily activity bars, top artists) and
  chronological `History` list; `Playlists` persistence (`Top Tracks · Last 7 days`);
  and `4 Weeks` / `6 Months` Rewind slides with Play Top Tracks & Save. Still
  pending: `History` pagination `Load more` (> 50 entries), `Year` calendar
  arrow switcher, Rewind keyboard (`←`/`→`/`Space`/`Esc`) & `Eco` mode check,
  Android TECNO KJ5 & Windows runtime checks, 30s screencast (`AGENTS.md` §6),
  and CI build verification for `ba08b54`.
- **Keyboard shortcuts check for `9f9f6d7` & `b017576` (Linux E5800 keys verified, CI #193 green, Windows pending).**
  Linux E5800 manual checklist passed: Space with and without focused button, `←`/`→` seek 5 s
  with hold-to-repeat, `Ctrl+←`/`→` previous/next, `Ctrl+↑`/`↓` volume 5 % / 1 % with fine control
  stopping at the loud-volume limit, and no interference while typing in *Search*. Still pending:
  Windows runtime check of the same keys, and the Settings "Keyboard Shortcuts" list (7 rows).
- **Physical verification for `10fe6d6` (Volume & ReplayGain, schema 26).**
  CI #193 is green across Android/Linux/Windows. Verify on
  Linux E5800 and Android TECNO KJ5: upgrade without data loss (schema 25 → 26),
  live volume slider & `-`/`+` steps, `Fine Volume Control` (`1%` vs `5%`),
  `Confirm Loud Volume` dialog (`60/70/80/90%`), `ReplayGain Mode`
  (`OFF`/`TRACK`/`ALBUM`), `Pre-Amp` (`-12..+12 dB`), and `Prevent Clipping`
  (desktop `150%` ceiling when off; Android capped at `100%`).
- **Android check for `06fc5e3` & `9f65ca7` (crossfade transition UI, live sheet).**
  Linux E5800 verified pill, Mini-Player subtitle, live curve sheet, pause
  state, and startup deferral feel; CI Run #190 (`903cd6a`) passed all jobs.
  Android physical check remains pending. Also note UX backlog: pre-transition
  countdown notice before fade starts.
- **Windows runtime check for `78c588f` (SMTC, Tray, `minimizeToTrayOnClose`).**
  CI Run #190 (`903cd6a`) confirmed Android/Linux/Windows builds green
  (`nexo-android-apk = 31.6 MB`, `nexo-linux-x64 = 13.9 MB`,
  `nexo-windows-x64 = 23.4 MB`; deltas `+0.1` / `+0.0` / `+0.2 MB` vs CI #183,
  within `AGENTS.md` §7 `<= 2 MB`). Windows runtime verification (SMTC overlay,
  `assets/icon.ico` tray, hide-to-tray, clean exit) remains pending. Note benign
  Linux teardown warning on `windowManager.destroy()`
  (`FlutterEngineRemoveView` / `GLib-GObject-CRITICAL`, exits cleanly).
- **Android `MediaDataManager` ENOENT cover log (`2026-12-29`, non-blocking).**
  Observed once in TECNO KJ5 `logcat` (`893c48d`): `MediaDataManager` logged
  `FileNotFoundException` for a missing cached cover JPEG under
  `files/covers/` (possible stale `songs.cover_art_path`). Check whether it
  recurs across tracks.
- **Phase 1C (`25f9a02`..`5bd54a5`) remaining verification.**
  - Linux E5800 + GT 610 (`2026-12-28` / `2026-12-29`): verified tonal
    `SoftCard`, jump-free `QueueTabStrip`, smooth `MiniPlayer` expand/minimize/swipe,
    and `[audio.latency]` on `5bd54a5` (`load_active = 623–940 ms` in `mpv`,
    `open_queue_ms = 805–966 ms` with SQLite `~21–26 ms`, `resume_ms = 0–3 ms`,
    `preload_inactive = 401–1003 ms` off critical path, `switch_queue same_song = 40–115 ms`).
    Whole-app UI sluggishness and DevTools Performance frame timings
    (`UI ms` vs `Raster ms`) remain open to isolate GPU compositor ceiling vs
    background `mpv` contention.
  - Android TECNO KJ5 (`2026-12-28`, `9ad51ae` / CI #177): verified upgrade
    without data loss (schema 22), `PlaylistsScreen` swipe + Undo position
    restore + Delete confirmation, `SearchScreen` + `SongContextMenu` (plain
    Like button pops without burst animation; burst stays on *Now Playing*),
    `FoldersScreen`/`FolderManagementScreen` labels + rescan prompt, and
    `Restore Backup` `"Opening backup picker..."` SnackBar.
  - Windows build/runtime check for `"Nexo"` window title and version metadata
    (`e3fc3a9`) and `actions/setup-java@v5` verified clean in CI Run #177.
- **Phase 1B (`657a44f`) remaining verification.**
  Verified on TECNO KJ5 (`2026-12-28`): Auto crossfade pause mid-transition +
  `play()` resumed with exact remaining fade duration without stretching, and
  lyric offset (`±0.1s` / `±1.0s`) persisted across force-close + reopen.
  Still pending: speed-scaled crossfade, `LyricsParser` edge files (`[offset:...]`,
  enhanced chorus lines), `AddToPlaylistDialog` error feedback, `MarqueeText`,
  live `imageCache` cap check, and 30s screencast (`AGENTS.md` §6, §10).
- **Phase 1A (`5c27eae`) remaining evidence.** Verified `2026-12-26`:
  Linux 5-song backup/progress + `0–300 s` slider OK; Android TECNO KJ5
  upgrade/open OK (`boot pss_mb = 110.2 MB` pre / `104.1 MB` post), 15s slider
  OK, `~1.49 GB` backup with `STORE` finished in `~65 s` (`max_rss_mb = 247.5 MB`,
  `periodic pss_mb = 118.8–157.2 MB`), restore showed live progress without
  freezing after `"Restore & Exit"`. Still pending: 30s screencast, live
  `For You` play logging at new cap, and optional `GZIP` baseline comparison.
- **T5 / *For You* threshold sliders / pluralization device verification.**
  Implementation and tests passed on `f904824`; 30s screencast and device check
  (sliders, live recording, Artist/Genre scroll, `refresh()` hiding missing
  tracks) remain pending (`AGENTS.md` §6, §10).
- **Memory evidence gaps (ADR-004 §4).** Large library, browsing peaks, idle
  with UI visible, crossfade transitions, Windows, and Android targets.
- **N1 / T2 / Fase 1b device screencasts.** Pending 30s screencasts.
- **T7 platform format-decode audit.** Standalone AC4 containers and full
  cross-platform matrix.
- **TECNO KJ5 `scan_profile` & E5800 GT 610 raster profile.** Measure real scan
  bottleneck before native rewrites, and profile desktop raster vs Dart build
  time (`flutter run --profile` DevTools Performance tab) before considering any
  toolkit migration.
- **T4.** No reliable source or Git evidence recovered. Evidence gap.

### Phase 1C — Remaining Non-Blocking Hygiene
- **Surface failed-scan count in UI (SnackBar/summary).** (`d4460e6` logs via
  `CrashLogger` only.)
- **Remaining audit cleanups from `docs/AUDIT.md`:** full-catalog artist/album
  counts in `SearchScreen`, and routing the remaining ~12 presentation files
  through `UseCase`s (`AGENTS.md` §2; `for_you_provider.dart` and new stats
  providers now route through `UseCase`s in `ba08b54`).
- **Linux Alt-Tab `Com exam...` label (`APPLICATION_ID`), Wayland/`.desktop`, & 30s screencast.**
  Note `mpris:artUrl` confirms `path_provider_linux` currently stores data
  under `~/.local/share/com.example.nexo/` — verify storage-path migration
  impact before changing `APPLICATION_ID`, add `nexo.desktop` (matching MPRIS
  `DesktopEntry: nexo` for real app icon in XFCE PulseAudio panel), verify on
  Wayland.
- **Linux exit freeze / `SIGSEGV` in NVIDIA 390.157 EGL teardown.**
  `libnvidia-eglcore.so.390.157` / `libEGL_nvidia.so.0` + non-blocking MPV logs
  (`subs-fallback`, `lavf: No cache data directory supplied`).
- **Process / CLI hygiene & Drift test warnings:** amend `AGENTS.md` §5 &
  `CONVENTIONS.md` if allowing targeted diffs, verify `repomix` ignores,
  upgrade remaining Node 20 GitHub Actions (`checkout`, `cache`,
  `upload-artifact`, `download-artifact`) once verified on Node 24, and
  silence/fix multiple `AppDatabase` warnings in repository tests (still
  printed on `ba08b54`).

### Phase 2 — Core Player Features (feasible on target hardware)
- **Crossfade / AutoMix polish:** true automatic mixing behavior and optional
  pre-transition countdown notice (Phase 2/3 lightweight Dart) before the live
  sheet starts. *(Transition UI, deferred Linux `mpv` preload & interactive live
  curve sheet completed in `06fc5e3` / `9f65ca7`.)*
- **Real Multi-Queue overhaul:** no duplicates option, lock queue,
  gapless/AutoMix/album-straight-through rules, local autoplay options &
  recommendation reset (lightweight `QueueSummary` tab strip completed in
  `657a44f`).
- **Real Equalizer DSP:** platform-native backend (Android / Linux / Windows),
  persistence, custom presets, pre-amp.
- **Listening statistics follow-ups (100% offline):** optional listening
  calendar grid, yearly milestone cards, and real `listened_ms` tracking
  without pauses/seeks if exact duration replaces track-duration estimation.
  *(Core offline stats, paginated history, ratio/habits, top artists/albums/songs,
  and dynamic Rewind completed in `ba08b54`.)*
- **Multi-selection** (desktop `Ctrl`/`Shift`, Android long-press).
- **Controls & headphones:** configurable keyboard shortcuts (fixed set and read-only Settings list
  done in `9f9f6d7` / `b017576`, see §6), auto-play on
  headphones/car connect (`off`/`reconnect`/`always`), pause when muted,
  shuffle library when empty. *(Android stop when cleared from recents completed
  in `893c48d`.)*
- **Lyrics enhancements:** keep screen on while viewing lyrics, text-size/view
  controls, album art beside lyrics, automatic fullscreen lyrics, romanization
  (tag-based / lightweight rules first; romanization as main line).

### Phase 3 — Design System, UI/UX Redesign & Personalization
- **Centralize `NexoTokens` + `ThemeExtension`:** replace hardcoded radii,
  shadows, and durations across screens to unlock consistent styling.
- **Full UI/UX redesign & fluid lightweight animations (no `BackdropFilter`):**
  Backup Create/Creating/Restoring, *Settings*, *For You*, *Now Playing*
  (Card/Full-screen, cover size, compact mode, Song Info/EQ/Speed controls),
  *Mini-Player* (`ValueNotifier` drag + track-change animations), *Song Info*
  (compact for phone & `640x480` + `SelectableText`), *AlphabeticalScrollView*,
  and detail screens for *Albums*, *Artists* (`maxLines: 2`/`Tooltip`),
  *Folders* (cover art, `Play All`, `⋮`, pagination, `song`/`songs`), *Genres*,
  and *Playlists* (`Play All`, reorder UI, `⋮`, counts), plus custom About UI
  (and optional burst animation on Like in `SongContextMenu`).
- **Customization & data-driven themes:** color palettes, AMOLED black, dynamic
  color, interface size, hide status bar, additional fonts (respecting `<=2 MB`
  per platform and preserving *Use System Font*), and importable/exportable
  **JSON-only** themes (no executable scripts).

### Phase 4 — R&D / Native / Hardware-Heavy (measure before committing)
- **Native metadata / audio analyzer (Rust or C/C++):** evaluate **only** after
  reading TECNO KJ5 `scan_profile` numbers (symlink overhead removed in
  `657a44f`); do not rewrite the playback engine (`just_audio` / `media_kit`).
  Covers T9.1 (ReplayGain for MP3/M4A/WAV/AIFF) and optional offline song
  analysis (silence, BPM/energy for beat matching, only while charging,
  clear-analysis).
- **Audio output R&D:** spatial audio, real skip silence, USB-DAC / Hi-Res
  exclusive output (platform-specific native APIs/drivers).
- **Heavy media / optional assets:** animated artwork & track artwork folder
  (RAM/battery impact vs `<=120 MB` Android ceiling; opt-in, off in Eco),
  music haptics, full offline CJK romanization dictionaries (`AGENTS.md` §7
  `<=2 MB` check).
- **T6 / T8 / Engine refactor.** Carried over from prior history.

## 6. Closed

| Milestone | Commit or PR | Evidence |
|---|---|---|
| Phase 2: offline listening statistics & dynamic Rewind | `ba08b54` (`2026-12-31`) | Added pure-Dart `listening_stats.dart` (`StatsPeriod`, `ListeningRewindPeriod`, `ListeningDateWindow`, `ListeningSummary`, `PlaybackHistoryPage`, `ListeningRewind`), SQL-aggregated & paginated queries in `UserMetricsRepositoryImpl` (using schema-22 `playback_history` indexes, `is_missing = 0`, `artist_splitter`), `UseCase`s in `listening_stats_usecases.dart` (incl. `GetForYouFeedUseCase` and `SaveTracksAsPlaylistUseCase`), Riverpod providers in `listening_stats_providers.dart`, `ListeningStatisticsScreen` (`Overview` + `History`), `ListeningRewindScreen` (no extra audio players/shaders/blur; segmented bar in `RepaintBoundary`, `Eco`/reduced-motion support, keyboard & touch navigation), and `ForYouScreen` integration. `dart format --output=none --set-exit-if-changed lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 505 passed, 1 skipped (+14 tests). Verified on Linux (`flutter run -d linux`) via 6 screenshots (`For You`, `Listening Statistics` Overview & History, `Playlists` saved list, `4 Weeks` & `6 Months` Rewind). Remaining runtime/device/CI checks tracked in section 5. |
| Phase 2: fixed desktop keyboard shortcuts & read-only Settings list | `9f9f6d7`, `b017576` (`2026-12-31`) | Space play/pause; `←`/`→` seek 5 s (hold-to-repeat); `Ctrl+←`/`→` previous/next; `Ctrl+↑`/`↓` volume 5 % (1 % with Fine Volume Control), stopping at the Confirm Loud Volume limit. Ignored while a text field has focus and with Alt/Shift/Meta. Bindings are a single `desktopShortcutBindings` list shared by the key handler and Settings → Keyboard Shortcuts (Linux/Windows only). No schema change. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 491 passed, 1 skipped. Verified on Linux E5800 (manual checklist). CI #193 green on `597d676` (Android/Linux/Windows builds). Windows runtime check pending in section 5. |
| Phase 2: Volume & ReplayGain options (schema 26) | `10fe6d6` (`2026-12-31`) | Added `ReplayGainConfig` (`off`/`track`/`album`, `preAmpDb` `-12..+12 dB`, `preventClipping`, desktop `150%` ceiling when off / Android `100%` OS cap), `ReplayGainModeConverter`, `PlaybackSettings` fields (`volume`, `fineVolumeControl`, `loudVolumeWarningPercent` `0/60/70/80/90%`), Drift schema 26 (`migration_v25_to_v26_test.dart`, `replay_gain_config_test.dart`), live volume/ReplayGain application in `NexoAudioHandler` (incl. crossfade) + startup `ref.listen` in `PlaybackController`, and `Settings → Audio Engine` UI with `-`/`+` steps and high-volume confirmation dialog. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 482 passed, 1 skipped (481 + 1 skipped full run + `migration_v19_to_v20_test.dart` 3/3 after line-69 revert). CI & physical checks pending in section 5. |
| Phase 2: interactive live crossfade curve sheet on *Now Playing* (CI #190) | `9f65ca7` (`2026-12-31`) | Added `progress` & `remainingDuration` to `PlaybackTransitionState` (throttled `>= 0.02` ticks in `NexoAudioHandler`), switched *Now Playing* and *Mini-Player* to `.select(...)` (0 rebuilds on progress ticks while closed), made *Now Playing* pill open `_LiveCrossfadeSheet` with single `_CrossfadeCurvePainter` (`cos`/`sin` smoothstep curves inside `RepaintBoundary`, `Complete Now` and `Settings` actions). `dart format lib test` 0 changed; `flutter analyze` 0 issues; CI Run #190 (`903cd6a`, `8m 25s`) green across Android (`31.6 MB`), Linux (`13.9 MB`), and Windows (`23.4 MB`). Verified live on Linux E5800. Android check pending in section 5. |
| Phase 2: crossfade transition feedback UI & deferred Linux `mpv` preload | `06fc5e3` (`2026-12-30`) | Added `PlaybackTransitionState`, `AudioPlayerRepository.transitionStream`, `transitionStateProvider`, tonal mixing pill in *Now Playing* and mixing subtitle in *Mini-Player* (`Mixing into…` / `Mixing →…` / `Crossfade paused`); deferred Linux `_playerB` preload via cancelable `Timer` (2 s crossfade, 4 s disabled, skipped in `eco` + `disabled`); added `nexo_audio_handler_transition_test.dart`. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 476 passed, 1 skipped. Verified on Linux E5800 (pill + Mini-Player + pause state OK; slight startup feel gain, whole-app UI lag still tracked). CI #190 green; Android check pending in section 5. |
| Phase 2: Linux custom D-Bus MPRIS (`NexoMprisService`), System Tray & `minimizeToTrayOnClose` (schema 25) | `78c588f` (`2026-12-30`) | Replaced `audio_service_mpris` with pure-Dart `NexoMprisService` over `dbus: ^0.7.14` (`Identity: Nexo`, `DesktopEntry: nexo`, `Shuffle`, `LoopStatus`, `Rate`, `Seek`, `SetPosition`, `Raise`, `Quit`, `Metadata` + `mpris:artUrl`); added `DesktopTrayService` (`tray_manager: ^0.5.3`, `window_manager: ^0.5.2`, `assets/icon.ico`, `libayatana-appindicator3-dev` on Linux CI) with automatic close-intercept fallback when no tray is available; added `minimize_to_tray_on_close` (default `true`) under Drift schema 25 (`migration_v24_to_v25_test.dart`, `app_preferences_test.dart`) + `Settings → Desktop Controls`. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 473 passed, 1 skipped; CI Run #190 green (`<= +0.2 MB` deltas). Verified on Linux E5800 (`flutter build linux --release`): `playerctl -l` prints `nexo`, `metadata` incl. `mpris:artUrl`, `shuffle On`, `loop Track`, tray icon + menu (`Show Nexo`/`Play-Pause`/`Next`/`Previous`/`Quit`), hide-to-tray on `X`, live Settings toggle. Windows check pending in section 5. |
| Phase 2: Linux MPRIS baseline & Windows SMTC wiring (CI #183) | `a599d08` (`2026-12-29`) | Added `audio_service_mpris: ^0.2.1` (MIT) and `audio_service_win: ^0.1.1` (MIT, bumped SDK constraint to `>=3.6.2 <4.0.0`), initialized `AudioService` on desktop with graceful fallback to in-process `NexoAudioHandler` logged via `CrashLogger`. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 469 passed, 1 skipped. CI Run #183 green (`7m 45s`): `nexo-android-apk = 31.5 MB`, `nexo-linux-x64 = 13.9 MB`, `nexo-windows-x64 = 23.2 MB`. Verified on Linux E5800 (`playerctl -l` + `metadata` incl. `mpris:artUrl` + XFCE PulseAudio controls). Windows SMTC runtime check remains in section 5. |
| Phase 2: Android configurable notification controls & `onTaskRemoved` (schema 24) | `1b4d4c9`, `2335057`, `893c48d` (`2026-12-29`) | Added 10 monochrome vector drawables + `android/app/src/main/res/raw/keep.xml` (fixing R8 release shrinking); explicit `android:stopWithTask="false"`; 2-slot `NotificationAction` pickers (`Left Button` default `Like`, `Right Button` default `Repeat`, auto-swap) under Drift schema 24 (`migration_v22_to_v23_test.dart`, `migration_v23_to_v24_test.dart`); `vsync`-free Like/Dislike sync via `GetInteractionUseCase` + direct `handler.setCurrentSongInteraction` (works minimized/screen off); `onTaskRemoved()` lifecycle log. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 469 passed, 1 skipped. Verified on TECNO KJ5 (`sdkInt: 33`): live 2-slot switching, minimized Like/Dislike sync with *Now Playing*, `Close` button (`custom-nexo.action.close` via `logcat` releasing both `ExoPlayerImpl` instances `cf21724`/`1864fa`), and Recents swipe (`stop=false playing=true` kept playing in `Copy_Crash_Log.txt`; `stop=true` stopped playback per owner check). `boot pss_mb = 87.6–95.6 MB`. |
| Audio startup preload off critical path & `[audio.latency]` telemetry | `5bd54a5` (`2026-12-29`) | Deferred `_preloadInactiveSlot` off `syncQueue()`'s critical path with epoch cancellation and serialized chain; made outgoing position persistence non-blocking on `togglePlayPause()` pause and `switchQueue()`; added lightweight `audio.latency` `Stopwatch` telemetry. E5800 Linux release measurements: `load_active = 623–940 ms` (`mpv`), `open_queue_ms = 805–966 ms` (`SQLite ~21–26 ms`), `resume_ms = 0–3 ms`, `preload_inactive = 401–1003 ms`, `switch_queue (same_song=true) = 40–115 ms`. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 459 passed, 1 skipped. |
| Phase 1C final hygiene & whitespace `sectionKey` fix | `9ad51ae` (`2026-12-28`) | Extracted shared `computeSectionKey` (`lib/core/utils/section_key.dart`, fixing whitespace-only `StateError` caught by `section_key_test.dart`); wrapped `PlaybackRepositoryImpl.deleteQueue` in a transaction + added defensive `isIn` chunking in `playback_repository_impl.dart` and `playlist_repository_impl.dart`; overrode `songRepositoryProvider` with `main()`'s instance so T9 recovery shares `_isScanning` and wired live `setPerformanceProfile` + `imageCache.maximumSize`; propagated `String?` errors from `SettingsController` and `UserMetricsController` (surfaced via SnackBar in `SettingsScreen`); added `SongContextMenu` (`⋮`) on `SearchScreen` song rows; added Android `FilePicker` pre-dialog notice in `SettingsScreen`; upgraded `actions/setup-java@v4` to `@v5` in `.github/workflows/build.yml`. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 459 passed, 1 skipped. Android TECNO KJ5 verified (`PlaylistsScreen` Undo/Delete, `SearchScreen` `⋮`, `FoldersScreen`, `FilePicker` notice); Windows runtime check pending in section 5. |
| Phase 1C regression tests (`25f9a02` + `e3fc3a9` coverage) | `677ce2b` (`2026-12-27`) | Added regression tests for `watchAllArtists`/`watchAllGenres`/`watchAllFolders` coalescing, `watchSongsByFolder` prefix boundary (`/music/Pop` vs `/music/Pop Rock/`), `AudioPlayerRepositoryImpl.resume()` async error/failure propagation, uppercase `.LRC` sidecar loading, and `UserMetricsRepositoryImpl.getDailyMix` `is_missing = 0` filtering inside `likedQuery`. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 456 passed, 1 skipped. |
| Phase 1C core cleanups, tonal `SoftCard`, blur toggle restoration & Windows `"Nexo"` metadata | `e3fc3a9` (`2026-12-27`) | Removed `BoxShadow` blur passes from `SoftCard` (tonal M3 border fast path); restored desktop lyrics blur toggle control in `now_playing_screen.dart` with GPU warning in `settings_screen.dart`; awaited `_handler.play()` in `AudioPlayerRepositoryImpl.resume()`; added uppercase `.ELRC`/`.SRLC`/`.LRC` sidecar support in `LyricsRepositoryImpl`; filtered `is_missing = 0` inside `UserMetricsRepositoryImpl.getDailyMix` `likedQuery` + chunked `isIn`; guarded `hasClients` and non-scrollable rail hiding in `AlphabeticalScrollView`; removed `300ms` delay and added `SelectableText` in `SongContextMenu`; added rescan guidance in `FolderManagementScreen`; added `song`/`songs` labels and empty state in `FoldersScreen`; updated `navigation_providers.dart` docstring; capitalized `"Nexo"` window title and version metadata in `windows/runner/main.cpp` and `Runner.rc`. `dart format` 0 changed; `flutter analyze` 0 issues; `flutter test` 450 passed, 1 skipped. Windows build/DevTools checks remain pending in section 5. |
| Phase 1C desktop/GT 610 fluidity & async `CrashLogger` batch | `25f9a02` (`2026-12-27`) | Disabled `ImageFiltered` lyrics blur on Linux/Windows (`now_playing_screen.dart`), removed per-card `AnimationController`/`AnimatedContainer` from `SoftCard`, replaced `IndexedStack` with on-demand active tabs in `HomeShell` (preserving `SearchScreen` query text on remount), eliminated `QueueTabStrip` per-build post-frame scheduling, converted `CrashLogger` to serialized async writes preserving log tail on rotation (`crash_logger_test.dart`), and added 350 ms `_coalesceStream` debouncing to `watchAllArtists`/`watchAllGenres`/`watchAllFolders`. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 450 passed, 1 skipped. E5800 `glxinfo` (`GeForce GT 610`), smooth unblurred lyrics, and `SearchScreen` tab-switch query preservation verified; DevTools raster check remains pending in section 5. |
| Phase 1B code, tests & CI #173: crossfade, `QueueSummary`, `playback_history` indexes (schema 22), lyrics, scanner, playlists & search virtualization | `657a44f` (`2026-12-26`, CI `2026-12-27`) | Reset stale `_crossfadeProgress`, fixed resume remaining duration & speed scaling, guarded unpopulated `silenceTrim` (gapless consecutive album tracks, conservative fallback); replaced eager `getAllQueues()` hydration with `QueueSummary` + `GetQueueSummariesUseCase`; added `idx_playback_history_song_id` and `idx_playback_history_timestamp` (schema 22, `migration_v21_to_v22_test.dart`); offloaded `readEmbeddedLyrics` via `Isolate.run`, fixed `LyricsParser` (`[offset:...]`, compressed enhanced chorus lines, segment speaker regex), and fixed `LyricOffsetNotifier` stale queue read + Riverpod assertion; eliminated per-file `resolveSymbolicLinksSync` in `audio_file_scanner.dart`; deferred Android notification prompt post-`runApp()` & wired live `imageCache` cap; added `PlaylistsScreen` delete dialog, Undo (`RestoreSongToPlaylistUseCase`), `TextEditingController` disposal, and `AddToPlaylistDialog` error propagation; fixed `MarqueeText` generation token race; virtualized `SearchScreen` via `SliverFixedExtentList.builder`. `dart format lib test` 0 changed; `flutter analyze` 0 issues; `flutter test` 449 passed, 1 skipped; CI Run #173 green across Android/Linux/Windows. Android verified Auto crossfade pause/resume & lyric offset persistence across force-close (`2026-12-28`). |
| Phase 1A code & tests: Backup/Restore offload, progress/`STORE`, and `0–300 s` cap (schema 21) | `5c27eae` (`2026-12-26`) | Moved `_validateExtractedDatabase` and `_clearMissingCoverPathsOnStagedDb` into restore worker isolate; added `BackupProgress` (`SendPort` + `ValueNotifier` UI progress dialogs); verified `archive 3.6.1` `zip_encoder.dart` and switched `covers/*` to `STORE` (`GZIP` kept on `nexo.sqlite`); migrated `Long-Track Cap` to `0–300 s` in `15 s` steps (default `60 s`) under Drift schema 21. `dart format` 0 changed; `flutter analyze` 0 issues; `flutter test` 431 passed, 1 skipped. Linux & Android TECNO KJ5 verified (`~1.49 GB` in `~65 s`, `max_rss_mb = 247.5 MB`); 30s screencast & cap play-log check remain pending in section 5. |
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