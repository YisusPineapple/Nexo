# ARCHITECTURE

Design document: structure, decisions and their reasons. It does not track
status.

- Current state and next steps: `STATUS.md`.
- Rules for assistants and contributors: `AGENTS.md`.
- Code-level rules: `CONVENTIONS.md`.
- Decision records: `docs/decisions/`.
- Sprint sources, historical: `docs/sprints/`.

Source comments cite §2.5 and §2.6 of this file. Renumbering those sections
needs a code change.

## 0. Glossary

- **T1 to Tn:** Sprint 9 tickets, numbered in merge order.
- **Phase 0 / Task N:** operational work (safety, restore validation, release
  readiness) that is not a Sprint 9 ticket.
- **Slice B:** Phase 0 contract-hardening work on the queue-end audio contract.
  Closed in `9a1f503`. See `docs/decisions/ADR_001_queue_end_audio_contract.md`.
- **P0 / P1:** a sprint blocker / a non-blocker that is still tracked.
- **A+A.1:** pagination route with `LIMIT`/`OFFSET` over functional `LOWER(...)`
  indexes. Chosen over keyset pagination on benchmark evidence (§2.2).
- **LRU:** the page cache in `SongsWindowNotifier`: 4 pages of 50 rows.
- **Dual buffer:** two `AudioPlayer` instances, one playing and one preloading,
  swapped at each transition (§2.1).
- **Audit labels** (H3, N1, F1, F2, F7): labels from the audit. They are not
  ticket IDs unless the owner assigns one.

## 1. Constraints

- **Hardware targets.** Android: MediaTek Helio G85, 2 GB RAM, 120 MB memory
  ceiling. Desktop: Intel Pentium E5800 (2010), 4 GB RAM, 250 MB ceiling.
  Details in `AGENTS.md` §1.
- **Lists.** Lists of 15,000 items or more use builders with a fixed
  `itemExtent`. Scanners emit streams (`AGENTS.md` §1).
- **Layers.** The domain is pure Dart. The data layer implements the domain
  interfaces. Presentation reaches the data only through use cases
  (`AGENTS.md` §2).
- **Results.** Repositories and use cases return `Result<T, Failure>`.
  Exceptions do not cross layer boundaries (`AGENTS.md` §2).
- **No telemetry.** No analytics, telemetry or remote configuration
  (`AGENTS.md` §7, and §3 below).

## 2. Design decisions

### 2.1 Audio engine

- `NexoAudioHandler` runs two players, `_playerA` and `_playerB`, behind
  `NexoAudioPlayerPort`. The port lets the engine run in tests without platform
  channels. Unifying the two players breaks gapless playback and crossfade
  (`AGENTS.md` §3).
- Crossfade runs on a periodic timer. Outgoing and incoming volumes follow a
  sine and cosine curve over a smoothstep progress. Pausing mid-transition
  freezes the progress in `_frozenProgress`, and `_checkCrossfadeTrigger` guards
  against `_frozenProgress > 0.0` or `!_activePlayer.playing` so late position
  ticks cannot re-trigger playback while paused.
- In auto modes, the crossfade length comes from the detected leading and
  trailing silence, between 2 and 8 seconds. It is capped at 30% of the shorter
  track, and at 4 seconds in the Eco profile.
- Gain follows ReplayGain (track gain, then album gain) against a -14 dB target.
  The factor is clamped to 1.0, so playback is only ever attenuated.
- Only true digital silence is trimmed. Quiet passages are left alone.
- The next track is preloaded inside `syncQueue()` and after each transition.
  Per ADR-002 Decision 1, failed preloads on `_inactivePlayer` are isolated in
  `try/catch`, logged locally via `CrashLogger`, and leave the inactive slot
  idle without aborting the active track.
- To keep Android `MediaSession` IPC under Binder limits for large libraries,
  `NexoAudioHandler` sends a sliding `±50`-item `MediaItem` window around
  `_currentIndex` to `AudioService` while preserving the full `_queue` in Dart.

### 2.2 Reactivity and pagination

- The Songs tab reads through `watchSongsWindow`, `watchSongsCount` and
  `watchAlphabeticalIndex` over the `songs` table (Drift `.watch()`). It never
  loads the whole library.
- Pages hold 50 rows. `SongsWindowNotifier` keeps at most 4 pages, about 200
  songs. Evicting a page cancels its subscription. When the count shrinks, pages
  beyond the new total are dropped. A change of sort or query starts again from
  page 0.
- Route A+A.1: `LIMIT`/`OFFSET` over functional indexes on `LOWER(title)`,
  `LOWER(track_artist_id)` and `LOWER(album_id)`, plus plain indexes on `year`,
  `duration_ms` and `date_added_utc_ms`. Schema 16 creates them and runs
  `ANALYZE`. On 15,000 rows on a development machine, the median at OFFSET
  10000 fell from 38.38 ms to 1.27 ms. Keyset pagination was rejected on those
  numbers. Source: `docs/sprints/Sprint9_P0_T2.md` §11.
- `watchSongsWindow` does not deduplicate. `Song.==` compares ids only, so a
  `distinct()` would hide content changes such as a new `coverArtPath`. The
  extra emissions are the price of that correctness. Batching the cover writes
  (§2.5 and `STATUS.md`) keeps them under control.
- Full-text queries declare `readsFrom: {_db.songs}` explicitly. Reactivity then
  follows the physical table that the scanner and the cover extraction write.
- Background cover writes flush in batches of 50 per transaction, or every 500
  ms, whichever comes first. The T2.1 benchmark went from 14,000 unbatched
  re-emissions to 280 batched.
- The alphabetical rail groups on `section_key`. The key is computed in Dart at
  scan time and stored. The grouping itself runs in SQL.

### 2.3 Queue end

- The domain marks the end of a queue with `currentIndex = -1`
  (`PlaybackQueue.withAdvancedToNext`, with `RepeatMode.off`).
- The engine behaves differently on purpose. While the queue is ended, the
  engine keeps `_currentIndex` on the last track and sets the latch `_isEnded`.
  The latch makes the end idempotent, so a second completion event cannot wrap a
  finished queue back to track 0. Only an explicit load of a valid index clears
  it (ADR-001 §10.4).
- While ended, play, next and previous do nothing (ADR-001 §10.7).
- The engine callbacks `onQueueAdvanced` and `onQueueEnded` share one FIFO
  serializer, `SerializedTaskQueue`. An advance enqueued before an end commits
  first, so a stale advance cannot revive a finished queue (ADR-001 §10.1).
- `PlaybackQueueCallbacks` holds no Riverpod or audio types, so the event
  sequences can be unit-tested. State is committed before persistence, so a
  second event never reads a stale value (ADR-001 §10.3).
- A failed save is logged without sensitive data, and it never blocks
  `stopEngine()` (ADR-001 §4).
- Error recovery follows ADR-002 Option 5A: a `decodeError` skips to the next
  track (bounded by a `min(5, queue.length)` consecutive-failure circuit breaker
  and halted under `RepeatMode.one`), while an `engineError` stops playback
  and surfaces immediately. `HandlePlaybackErrorUseCase` implements this rule
  and is wired into `PlaybackController._handleEngineError` via
  `AudioPlayerRepository.errorStream` and `_advanceQueue`.

### 2.4 Song identity

- `songs.id` is an `INTEGER PRIMARY KEY`, a rowid alias. Schema 15 introduced
  it, replacing the file path as the identity (`migration_v14_to_v15_test.dart`).
- The app does not hard-delete songs, so SQLite never recycles an id. Revisit
  this before adding hard deletes (`songs_table.dart`).
- The scanner upserts on `file_path`, which is `UNIQUE`. A rescan of the same
  path keeps its id, because the upsert does not write the id. A renamed or moved
  file has a new path, so the upsert inserts it as a new row. During a full
  `refresh()`, `SongRepositoryImpl` marks any active row whose `file_path` is no
  longer present (deleted, renamed, moved, excluded, or under a removed folder)
  as `is_missing = 1` without hard-deleting it, and catalog, grouped, and search
  queries filter `is_missing = 0`. If the original path reappears on a later
  scan, the upsert flips `is_missing` back to `0` and preserves the original id.
- Foreign keys are declared, but `PRAGMA foreign_keys` is off, so SQLite does not
  enforce them at runtime.

### 2.5 Cover art cache key

- Cover files are named by the SHA-256 of their raw bytes (`computeCoverId`).
  The name is stable across isolates and across runs, and identical images share
  one file.
- The previous key was `String.hashCode`. Dart seeds that hash per isolate and
  per process. The result was duplicate files within one scan (different
  isolates) and across restarts, plus collisions for album-less tracks.
- Schema 17 nulls every cached `cover_art_path`, in SQL only. The filesystem
  purge runs afterwards from `main.dart`. It is one-shot, guarded by the marker
  `cover_cache.v17.purged`, and best-effort: it never aborts the app.
- Evidence, development machine, 2026-09-17: a fresh scan produced 1,408 covers,
  all unique by SHA-256 name, and the same count after a restart. The previous
  cache had 58 duplicate files out of 923 on the same library.

### 2.6 Metadata reader

- `audio_metadata_reader`, pure Dart, is the only backend. `MetadataDatasource.read()`
  is asynchronous, so a future backend (T9.1) does not change its callers.
- `flutter_taglib` was removed. Its release package shipped a 32-bit ARM binary
  under `lib/arm64-v8a/`, which arm64 Android rejects. Every arm64 read failed,
  and songs fell back to "Unknown Artist", with no album and no cover.
- ReplayGain is read only from Vorbis comments (FLAC, Opus, Ogg Vorbis). MP3, M4A,
  WAV and AIFF return null even when the file carries ReplayGain tags. The
  regression tests pin this behavior. A backend change has to flip those
  assertions on purpose.
- Cover selection prefers the picture typed as front cover, and falls back to the
  first picture.
- Corrupt input collapses to empty metadata. The scan continues, and the row gets
  fallback values.
- Recovery: `refreshFallbackMetadata` re-reads rows with fallback values. It runs
  once per install, guarded by the marker `metadata_recovery.t9.done`, which is
  written only when a pass succeeds. A successful pass also starts cover
  extraction.
- `ExtractedMetadata.albumArtist` is populated from Vorbis (`ALBUMARTIST` /
  `ALBUM ARTIST`), MP3 (`bandOrOrchestra`), and APE (`albumArtist`), and stays
  null for MP4/RIFF containers where `audio_metadata_reader` does not expose it.
- Accepted limitations, for now:
  - The recovery predicate also matches album-less tracks that are not yet
    flagged `hasNoCover`. The one-time pass re-parses them once.
  - The recovery instance built in `main()` does not share `_isScanning` with the
    Riverpod instance. A manual rescan during recovery can start redundant
    isolates. SQLite WAL serializes the writes, so the worst case is wasted work,
    not corruption.

## 3. Non-goals

Nexo will not implement the following, by product decision and because of the
RAM ceiling. Do not reopen them before 1.0:

- Online streaming or third-party service integrations.
- Scrobbling (Last.fm, ListenBrainz). It requires network access.
- Android Auto or CarPlay.
- An in-app tag editor. Reading tags is in scope; writing them is not.
- Multi-device sync.
- Analytics, telemetry or remote configuration, in any form.