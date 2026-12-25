# Nexo Technical Audit Snapshot

Point-in-time factual snapshot completed on `2026-12-25` against `main` at
`0612387` (code anchor `f904824`, Drift `schemaVersion` 20).

This file records verified code observations, unmeasured hypotheses, and
explicit audit coverage limits. It does **not** track task status — `STATUS.md`
is the single source of truth for what is open, closed, and next
(`AGENTS.md` §12).

Status tags:
- **[Confirmed]** Verified directly in source files or `grep` output in this session.
- **[Unmeasured]** Real code pattern observed, runtime impact not yet benchmarked on target hardware.
- **[Not Inspected]** Deliberately omitted boilerplate or external dependency internals.

---

## 1. Verified Strengths (keep as-is)

- **[Confirmed]** Zero `BackdropFilter` occurrences across `lib/`.
- **[Confirmed]** Zero `StateNotifier` occurrences across `lib/`.
- **[Confirmed]** Zero `package:flutter` imports inside `lib/domain/`.
- **[Confirmed]** All 15 `Image.file` call sites in `lib/` specify `cacheWidth` and `errorBuilder`.
- **[Confirmed]** `AnimatedInteractionButton` (`_BurstPainter extends CustomPainter`) is used only twice on `now_playing_screen.dart` (not inside repeated list/grid items) and implements `shouldRepaint` (`AGENTS.md` §1 compliant).
- **[Confirmed]** `_EqCurvePainter` (`equalizer_screen.dart`) is a single non-repeating visualization.
- **[Confirmed]** `MainActivity.kt` offloads `MediaExtractor` onto `audioProbeExecutor`, caches `supportedAudioMimeTypes` lazily, shuts down the executor in `onDestroy()`, and keeps `AUDIO_CHANNEL_ID` aligned with `lib/main.dart` (`v7`).
- **[Confirmed]** `android/app/build.gradle.kts` enforces `validateReleaseSigning` (fails loudly when `android/key.properties` is missing/invalid; `AGENTS.md` §8 compliant).
- **[Confirmed]** `android/app/src/main/AndroidManifest.xml` declares no `INTERNET` permission (`AGENTS.md` §7 compliant).
- **[Confirmed]** `SerializedTaskQueue` prevents chain poisoning when an async task throws.
- **[Confirmed]** `SongMapper.toScannerUpdateCompanion` preserves `lyricOffsetMs`, `dateAddedUtcMs`, `leadingSilenceMs`, and `trailingSilenceMs` across rescans.
- **[Confirmed]** `FolderManagementScreen` guards `_isPickerOpen` against double-tap crashes and handles active scans safely.
- **[Confirmed]** Dual-buffer playback (`_playerA` / `_playerB`), `PlaybackQueueCallbacks` FIFO serialization, soft-delete `is_missing = 1` on `refresh()`, and SQL/LRU pagination on Songs/Artists/Genres are intact.

---

## 2. Audio Engine & Playback (`lib/data/audio/`, `lib/domain/entities/`)

- **[Confirmed]** **AutoMix / Intelligent crossfade uses unpopulated silence metadata** (`nexo_audio_handler.dart`, `_getActualCrossfadeDuration`): `CrossfadeMode.intelligent` and `CrossfadeMode.autoMix` share the exact same branch reading `leadingSilenceMs + trailingSilenceMs`. `_buildSong` in `song_repository_impl.dart` never populates `silenceTrim`, so both columns default to `0` (`< 500 ms`), causing an 8 s fade (4 s in Eco, capped at 30% of shorter track) for every song pair, including consecutive album tracks.
- **[Confirmed]** **Stale `_crossfadeProgress`** (`nexo_audio_handler.dart`, `_startCrossfade` / `_completeCrossfade`): `_completeCrossfade` resets `_frozenProgress` but not `_crossfadeProgress`, leaving it at `1.0` after a completed crossfade. Pausing before the next crossfade's first timer tick can latch `_frozenProgress = 1.0`.
- **[Confirmed]** **Crossfade resume duration math & speed scaling** (`nexo_audio_handler.dart`, `play` / `_startCrossfade`): resuming calls `_getActualCrossfadeDuration()` instead of the remaining fade duration, and wall-clock `DateTime.now().difference(startTime)` does not scale with `_currentSpeed`.
- **[Confirmed]** **No transition state stream exposed** from `NexoAudioHandler` for UI mixing feedback (*Now Playing* / *Mini-Player*).
- **[Confirmed]** **Hardcoded attenuation-only ReplayGain** (`nexo_audio_handler.dart`, `_loadSongIntoPlayer`): `targetDb = -14.0`, clamped to `0.0..1.0` (no toggle, no Track/Album mode selector, no pre-amp, no boost for quiet tracks).
- **[Confirmed]** **`onTaskRemoved` not overridden** in `NexoAudioHandler` (needed for configurable stop-on-swipe-away vs keep-alive on Android).
- **[Confirmed]** **`AudioPlayerRepositoryImpl.resume()`** calls `unawaited(_handler.play())` and always returns `const Ok(null)`, hiding asynchronous play errors.

---

## 3. Backup, Scanner, Metadata, Logging & Startup

- **[Confirmed]** **Synchronous SQLite calls on main isolate during restore** (`backup_repository_impl.dart`, `restoreBackup`): `_validateExtractedDatabase` (`PRAGMA integrity_check;`) and `_clearMissingCoverPathsOnStagedDb` (`UPDATE songs ...`) execute outside `Isolate.run`. All `grep`-flagged `*Sync` calls in `backup_repository_impl.dart` execute inside `Isolate.run`.
- **[Unmeasured]** Whether the freeze reported during large-backup restores comes primarily from `PRAGMA integrity_check;`, `ZipDecoder`, or lack of progress reporting under `PopScope(canPop: false)`.
- **[Confirmed]** **No progress stream / `SendPort`** in either `createBackup` or `restoreBackup`.
- **[Confirmed / Unmeasured]** `createBackup` calls `encoder.addFile(...)` without an explicit compression level on `.jpg`/`.png` covers. In `archive 3.6.1` (`lib/src/io/zip_file_encoder.dart`), `addFile` defaults to `GZIP = 1`; passing `ZipFileEncoder.STORE` (`0`) sets `archiveFile.compress = false` and passes `ArchiveFile.stream(...)` over `InputFileStream`. **[Not Inspected]** `zip_encoder.dart`'s internal handling of `compress = false` — benchmark RAM and duration before changing.
- **[Confirmed]** **Per-file symlink resolution on main isolate** (`audio_file_scanner.dart`, `_canonicalFilePath`): `file.resolveSymbolicLinksSync()` runs for every discovered audio file while `_scanAndPersist` iterates `scanner.scan(...)` on the main isolate.
- **[Unmeasured]** Actual share of TECNO KJ5's `859.8 s` cold scan attributable to `resolveSymbolicLinksSync()` vs `amr.readAllMetadata` vs `cacheCoverArt` vs `flushBatch` (read `scan_profile` logs before evaluating native C/C++/Rust extractors).
- **[Confirmed]** **`MetadataDatasource._parseDbValue`** only strips exact `' dB'` (case- and space-sensitive).
- **[Confirmed]** **`CrashLogger`** performs synchronous file checks/writes (`existsSync`, `lengthSync`, `writeAsStringSync`), truncates the entire log on rotation (`> 2 MB`) instead of retaining recent entries, and reads the whole file into memory in `readLog()`.
- **[Confirmed]** **`main.dart` startup**: `await Permission.notification.request()` executes before `runApp()` (and `OnboardingScreen` requests it a second time); `PaintingBinding.instance.imageCache.maximumSizeBytes` is applied only once at startup (not updated live on `PerformanceProfile` change); `_recoverT9MetadataOnce` creates a separate `SongRepositoryImpl` instance that does not share `_isScanning` with Riverpod (also documented in `ARCHITECTURE.md` §2.6).

---

## 4. Database, Multi-Queue, Playlists, Providers & Metrics

- **[Confirmed]** **`getAllQueues()` eager hydration** (`playback_repository_impl.dart`, consumed by `queue_manager_provider.dart`): hydrates every `Song` row (`current` + `preShuffle`) for every stored queue into RAM at once.
- **[Confirmed]** **`saveQueue()`** deletes and re-inserts all `queue_songs` rows for that queue on each save; **`deleteQueue()`** deletes `playbackQueues` and `queueSongs` outside a single transaction.
- **[Confirmed / Nuance]** `isIn(referencedIds)` (`playback_repository_impl.dart`) and `isIn(songIds)` (`playlist_repository_impl.dart`) are not chunked. SQLite >= 3.32.0 defaults `SQLITE_MAX_VARIABLE_NUMBER` to **`32,766`** (Nexo uses `sqlite3 3.5.0`), so this is **not** a crash at `> 999` songs; chunking is defensive hardening only for extreme queues (`> 32,766` IDs) or older system SQLite libraries.
- **[Confirmed]** **`playback_history` has no secondary indexes** (`playback_history_table.dart` and `app_database.dart` `CREATE INDEX` grep show indexes only on `songs`). Adding indexes on `song_id` and `timestamp_utc_ms` is recommended before building extended history / Recap / Wrapped queries.
- **[Confirmed / Nuance]** In `user_metrics_repository_impl.dart`, `getDailyMix`'s `likedQuery` selects `LIMIT ?` from `item_interactions` without filtering `is_missing = 0`. `_fetchSongsByIds` **does** filter `t.isMissing.equals(false)`, so missing songs are not returned — the `likedLimit` quota can simply under-fill when liked tracks are missing.
- **[Confirmed]** **Legacy schema-19 column `play_log_threshold`** remains on `app_preferences_table` with default `'quarter'` for backwards-safe migration after schema 20 added `play_log_threshold_percent` and `play_log_max_cap_minutes`.
- **[Confirmed]** **Silent write failures in controllers**:
  - `PlaylistController` (`playlist_providers.dart`): `createPlaylist`, `deletePlaylist`, `addSong`, `removeSong`, and `renamePlaylist` discard `Err` results; `AddToPlaylistDialog` calls `addSong` without awaiting and always shows `'Added to ...'`.
  - `SettingsController._applyAndSave` (`settings_providers.dart`): logs errors via `debugPrint` only and returns `void`.
  - `UserMetricsController.toggleInteraction` (`user_metrics_providers.dart`): discards `Err` results.
  - `LyricOffsetNotifier.updateOffset` (`lyrics_provider.dart`): writes to SQLite without awaiting/handling `Err` and does not update the in-memory `Song` inside `playbackControllerProvider`, so rebuilding `LyricOffsetNotifier` reads the stale offset from the queue.
- **[Confirmed]** **Stale comment**: `navigation_providers.dart` still describes `(Songs=0 ... Playlists=5)` while `HomeShell` has 3 destinations (`For You=0`, `Search=1`, `Library=2`).
- **[Confirmed]** **Clean Architecture direct repository usage (`AGENTS.md` §2)**: 13 files under `lib/presentation/` invoke repository providers directly without a `UseCase` (excluding DI/UseCase wiring in `repository_providers.dart`, `app_version_provider.dart`, and `library_providers.dart`):
  `songs_window_provider.dart`, `library_folder_providers.dart`, `app_preferences_provider.dart`, `for_you_provider.dart`, `lyrics_provider.dart`, `playback_providers.dart`, `queue_manager_provider.dart`, `backup_providers.dart`, `settings_providers.dart`, `grouped_library_providers.dart`, `playlist_providers.dart`, `user_metrics_providers.dart`, and `songs_screen.dart`.

---

## 5. Lyrics, UI/UX, Theme System & Platforms

- **[Confirmed]** **`LyricsRepositoryImpl.getLyrics`** invokes `MetadataDatasource.readEmbeddedLyrics` (`amr.readAllMetadata`) synchronously on the main isolate, and `_sidecarExtensions` checks lowercase `.elrc`, `.srlc`, `.lrc` only.
- **[Confirmed]** **`LyricsParser.parse`**:
  - `_speakerPrefixRegex` runs inside `_cleanText` on every enhanced-LRC word segment, so legitimate words like `male`, `female`, `duet`, or `vox` can be stripped mid-line.
  - `[offset:...]` metadata lines are skipped instead of applied.
  - Compressed lines with multiple leading timestamps + enhanced segments only emit `leadingTimestamps.first`, dropping additional timestamps.
- **[Confirmed]** **`now_playing_screen.dart`**: uses `ImageFiltered(imageFilter: ImageFilter.blur(...))` on visible non-active lyric lines when blur is enabled and not in Eco mode (**[Unmeasured]** GPU cost on Helio G85); fixed `itemExtent` in `_LyricsView` for timed lyrics; lacks Song Info / EQ / Speed / Crossfade-status UI and keep-screen-on support; outer `GestureDetector` vertical drag wraps `_LyricsView`.
- **[Confirmed]** **`mini_player.dart`**: calls `setState` per drag frame (rather than `ValueNotifier` + `Transform.translate`); lacks animated track-change transitions and Crossfade/AutoMix status feedback.
- **[Confirmed]** **`search_screen.dart`**: uses eager `ListView(children: [for ...])` for song results (up to `_maxSearchResults = 500`) instead of `ListView.builder`; `_buildArtistSummary` / `_buildAlbumSummary` derive counts from the capped/query-filtered `results.songs` list; lacks `SongContextMenu` (`⋮`) on song rows.
- **[Confirmed]** **`playlists_screen.dart`**: `TextEditingController` in `_showCreateOrRenameDialog` is never disposed; `_PlaylistAction.delete` deletes a playlist immediately with no confirmation dialog; `Dismissible` removes songs with no Undo; `createPlaylist`/`renamePlaylist` errors are ignored (`unawaited`); `PlaylistDetailScreen` lacks `Play All`, reorder UI, song count, and `SongContextMenu`.
- **[Confirmed]** **`folders_screen.dart`**: `FoldersScreen` shows raw `${folder.songCount}` without `song`/`songs` label; `FolderDetailScreen` lacks cover art, `Play All`, `SongContextMenu`, empty state, and pagination.
- **[Confirmed]** **`folder_management_screen.dart`**: removing an indexed folder or adding an excluded folder does not notify the user that a rescan (`refresh()`) is required to hide those tracks via `is_missing = 1`.
- **[Confirmed]** **`alphabetical_scroll_view.dart`**: duplicates section-key normalization from `song_repository_impl.dart`; shows the rail when `_sections.length > 1` without checking scrollability; calls `widget.controller.jumpTo(offset)` without verifying `hasClients`.
- **[Confirmed]** **`song_context_menu.dart`**: Like/Dislike buttons wait `Future.delayed(300ms)` and pop without awaiting `toggleInteraction`; Song Info `AlertDialog` uses a fixed `160x160` cover and stacked non-selectable `_InfoRow`s that crowd small screens (`640x480`).
- **[Confirmed]** **`queue_tab_strip.dart`**: schedules `WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToActive())` on every `build()` when `queues.length > 1`; uses a `GlobalKey` that becomes a no-op if the active tab is scrolled offscreen.
- **[Confirmed]** **`marquee_text.dart`**: `_stopAnimation()` cancels `_timer`, but the recursive async loop (`await Future.delayed` + `animateTo`) is not cancelled with a generation token, so an old loop waking up after `didUpdateWidget` can race a newly started loop. Uses `ShaderMask` (`BlendMode.dstIn`) when overflowing (wrapped in `RepaintBoundary` in callers).
- **[Confirmed]** **`NexoTokens` adoption**: `grep -rn "NexoTokens" lib/` shows usage **only** in `lib/presentation/widgets/soft_card.dart`. Most screens hardcode radii, shadows, and animation durations.
- **[Unmeasured]** `SoftCard` wraps every list/grid item in a `ConsumerStatefulWidget` with its own `AnimationController` and `AnimatedContainer` (used inside `Artists`, `Albums`, `Genres`, `Folders`). Profile scroll smoothness/allocations on 15,000+ lists on Helio G85.
- **[Confirmed]** **`for_you_screen.dart`**: only 3 static sections, no `RefreshIndicator`, hardcoded `queueIdStr: 'for_you_queue'`, no history browser / Recap / Wrapped views.
- **[Confirmed]** **`equalizer_screen.dart`**: UI preview only (not wired to DSP/audio backends, not persisted).
- **[Confirmed]** **`home_shell.dart`**: `IndexedStack` keeps `ForYouScreen`, `SearchScreen`, and `LibraryHubScreen` mounted in memory simultaneously.
- **[Confirmed]** **`notification_diagnostics_screen.dart`**: clean Android-only helper; `Clipboard.setData` is unawaited; copy is tailored to Transsion/HiOS.
- **[Confirmed]** **`MainActivity.kt`**: `openAutostartSettings` handles `com.transsion.phonemanager` before falling back to generic app details (no OEM-specific entries for Xiaomi/Oppo/Realme/Vivo).
- **[Confirmed]** **`windows/runner/main.cpp` & `Runner.rc`**: window title (`L"nexo"`) and version metadata (`FileDescription`, `InternalName`, `ProductName`) are lowercase `"nexo"`.

---

## 6. Deliberately Not Inspected

- **[Not Inspected]** Drift-generated `*.g.dart` files, trivial single-method `TypeConverter`s, simple pure domain entity/value-object boilerplate, and test files (except migration/repository/provider tests touched earlier).
- **[Not Inspected]** External package internal `archive-3.6.1/lib/src/zip_encoder.dart` and `zip_decoder.dart` (inspect/benchmark before relying on `ZipFileEncoder.STORE` in `archive 3.6.1`).