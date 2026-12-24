// lib/domain/value_objects/song_id.dart
//
// Zero-cost, compile-time-only wrapper around a Song's unique
// identifier. Implemented as a Dart 3 extension type rather than a
// wrapped class: at runtime a SongId IS the underlying int value (no
// boxing, no extra heap allocation per song), which matters when up to
// 15,000 Song entities are held in memory for library scrolling. The
// type system still prevents accidentally passing a SongId where an
// ArtistId or AlbumId is expected — a mistake plain int ids would
// allow silently.
//
// This is the SQLite-assigned INTEGER PRIMARY KEY (the rowid alias of
// the `songs` table), NOT the file path. It stays stable across rescans
// of the same `file_path` (the scanner's UNIQUE upsert key). Renaming or
// moving a file changes its `file_path`, so the scanner inserts the new
// path as a new row with a new SongId and marks the previous row
// `is_missing = 1` on `refresh()` instead of hard-deleting it. See
// `songs_table.dart` for the no-hard-delete invariant this relies on.
extension type const SongId(int value) {}
