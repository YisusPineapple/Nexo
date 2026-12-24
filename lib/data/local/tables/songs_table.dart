import 'package:drift/drift.dart';

import '../converters/audio_format_converter.dart';
import '../converters/string_list_converter.dart';

@DataClassName('SongRow')
class Songs extends Table {
  /// Stable, opaque identity for this song, assigned by SQLite as the
  /// table's rowid alias. Kept stable across rescans of the same
  /// `filePath`. Do not hard-delete rows from this table (mark missing
  /// files with [isMissing] instead so SQLite never recycles ids).
  IntColumn get id => integer()();

  TextColumn get title => text()();
  TextColumn get trackArtistId => text()();
  TextColumn get albumArtistId => text().nullable()();
  TextColumn get albumId => text().nullable()();
  IntColumn get trackNumber => integer().nullable()();
  IntColumn get trackTotal => integer().nullable()();
  IntColumn get discNumber => integer().nullable()();
  IntColumn get discTotal => integer().nullable()();

  IntColumn get durationMs => integer()();

  /// UNIQUE on purpose: the file path is the upsert key for the scanner.
  /// Renaming or moving a file produces a new row; the old row is marked
  /// [isMissing] during library refresh rather than deleted.
  TextColumn get filePath => text().unique()();

  TextColumn get format => text().map(const AudioFormatConverter())();
  IntColumn get fileSizeBytes => integer()();
  IntColumn get fileModifiedUtcMs => integer().withDefault(const Constant(0))();

  TextColumn get genreNames => text().map(const StringListConverter())();

  IntColumn get year => integer().nullable()();
  TextColumn get coverArtPath => text().nullable()();
  IntColumn get leadingSilenceMs => integer().withDefault(const Constant(0))();
  IntColumn get trailingSilenceMs => integer().withDefault(const Constant(0))();
  RealColumn get replayGainTrackDb => real().nullable()();
  RealColumn get replayGainAlbumDb => real().nullable()();

  IntColumn get dateAddedUtcMs => integer()();

  /// Soft-delete flag set when a previously indexed file is no longer found
  /// on `refresh()` (deleted, moved, renamed, excluded, or folder removed).
  /// Library queries filter `is_missing = 0`; a rescan finding the same
  /// `filePath` flips this back to `false`.
  BoolColumn get isMissing => boolean().withDefault(const Constant(false))();

  IntColumn get lyricOffsetMs => integer().withDefault(const Constant(0))();

  BoolColumn get hasNoCover => boolean().withDefault(const Constant(false))();

  TextColumn get sectionKey => text().withDefault(const Constant('#'))();

  TextColumn get composer => text().nullable()();
  TextColumn get publisher => text().nullable()();
  TextColumn get copyright => text().nullable()();
  TextColumn get isrc => text().nullable()();
  TextColumn get upc => text().nullable()();
  TextColumn get comment => text().nullable()();
  BoolColumn get isExplicit => boolean().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
