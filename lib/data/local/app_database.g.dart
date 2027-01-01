// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SongsTable extends Songs with TableInfo<$SongsTable, SongRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _trackArtistIdMeta =
      const VerificationMeta('trackArtistId');
  @override
  late final GeneratedColumn<String> trackArtistId = GeneratedColumn<String>(
      'track_artist_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _albumArtistIdMeta =
      const VerificationMeta('albumArtistId');
  @override
  late final GeneratedColumn<String> albumArtistId = GeneratedColumn<String>(
      'album_artist_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _albumIdMeta =
      const VerificationMeta('albumId');
  @override
  late final GeneratedColumn<String> albumId = GeneratedColumn<String>(
      'album_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _trackNumberMeta =
      const VerificationMeta('trackNumber');
  @override
  late final GeneratedColumn<int> trackNumber = GeneratedColumn<int>(
      'track_number', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _trackTotalMeta =
      const VerificationMeta('trackTotal');
  @override
  late final GeneratedColumn<int> trackTotal = GeneratedColumn<int>(
      'track_total', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _discNumberMeta =
      const VerificationMeta('discNumber');
  @override
  late final GeneratedColumn<int> discNumber = GeneratedColumn<int>(
      'disc_number', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _discTotalMeta =
      const VerificationMeta('discTotal');
  @override
  late final GeneratedColumn<int> discTotal = GeneratedColumn<int>(
      'disc_total', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _durationMsMeta =
      const VerificationMeta('durationMs');
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
      'duration_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _filePathMeta =
      const VerificationMeta('filePath');
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
      'file_path', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  @override
  late final GeneratedColumnWithTypeConverter<AudioFormat, String> format =
      GeneratedColumn<String>('format', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<AudioFormat>($SongsTable.$converterformat);
  static const VerificationMeta _fileSizeBytesMeta =
      const VerificationMeta('fileSizeBytes');
  @override
  late final GeneratedColumn<int> fileSizeBytes = GeneratedColumn<int>(
      'file_size_bytes', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _fileModifiedUtcMsMeta =
      const VerificationMeta('fileModifiedUtcMs');
  @override
  late final GeneratedColumn<int> fileModifiedUtcMs = GeneratedColumn<int>(
      'file_modified_utc_ms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> genreNames =
      GeneratedColumn<String>('genre_names', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<List<String>>($SongsTable.$convertergenreNames);
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
      'year', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _coverArtPathMeta =
      const VerificationMeta('coverArtPath');
  @override
  late final GeneratedColumn<String> coverArtPath = GeneratedColumn<String>(
      'cover_art_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _leadingSilenceMsMeta =
      const VerificationMeta('leadingSilenceMs');
  @override
  late final GeneratedColumn<int> leadingSilenceMs = GeneratedColumn<int>(
      'leading_silence_ms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _trailingSilenceMsMeta =
      const VerificationMeta('trailingSilenceMs');
  @override
  late final GeneratedColumn<int> trailingSilenceMs = GeneratedColumn<int>(
      'trailing_silence_ms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _replayGainTrackDbMeta =
      const VerificationMeta('replayGainTrackDb');
  @override
  late final GeneratedColumn<double> replayGainTrackDb =
      GeneratedColumn<double>('replay_gain_track_db', aliasedName, true,
          type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _replayGainAlbumDbMeta =
      const VerificationMeta('replayGainAlbumDb');
  @override
  late final GeneratedColumn<double> replayGainAlbumDb =
      GeneratedColumn<double>('replay_gain_album_db', aliasedName, true,
          type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _dateAddedUtcMsMeta =
      const VerificationMeta('dateAddedUtcMs');
  @override
  late final GeneratedColumn<int> dateAddedUtcMs = GeneratedColumn<int>(
      'date_added_utc_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _isMissingMeta =
      const VerificationMeta('isMissing');
  @override
  late final GeneratedColumn<bool> isMissing = GeneratedColumn<bool>(
      'is_missing', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_missing" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _lyricOffsetMsMeta =
      const VerificationMeta('lyricOffsetMs');
  @override
  late final GeneratedColumn<int> lyricOffsetMs = GeneratedColumn<int>(
      'lyric_offset_ms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _hasNoCoverMeta =
      const VerificationMeta('hasNoCover');
  @override
  late final GeneratedColumn<bool> hasNoCover = GeneratedColumn<bool>(
      'has_no_cover', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("has_no_cover" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _sectionKeyMeta =
      const VerificationMeta('sectionKey');
  @override
  late final GeneratedColumn<String> sectionKey = GeneratedColumn<String>(
      'section_key', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('#'));
  static const VerificationMeta _composerMeta =
      const VerificationMeta('composer');
  @override
  late final GeneratedColumn<String> composer = GeneratedColumn<String>(
      'composer', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _publisherMeta =
      const VerificationMeta('publisher');
  @override
  late final GeneratedColumn<String> publisher = GeneratedColumn<String>(
      'publisher', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _copyrightMeta =
      const VerificationMeta('copyright');
  @override
  late final GeneratedColumn<String> copyright = GeneratedColumn<String>(
      'copyright', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isrcMeta = const VerificationMeta('isrc');
  @override
  late final GeneratedColumn<String> isrc = GeneratedColumn<String>(
      'isrc', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _upcMeta = const VerificationMeta('upc');
  @override
  late final GeneratedColumn<String> upc = GeneratedColumn<String>(
      'upc', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _commentMeta =
      const VerificationMeta('comment');
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
      'comment', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isExplicitMeta =
      const VerificationMeta('isExplicit');
  @override
  late final GeneratedColumn<bool> isExplicit = GeneratedColumn<bool>(
      'is_explicit', aliasedName, true,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_explicit" IN (0, 1))'));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        title,
        trackArtistId,
        albumArtistId,
        albumId,
        trackNumber,
        trackTotal,
        discNumber,
        discTotal,
        durationMs,
        filePath,
        format,
        fileSizeBytes,
        fileModifiedUtcMs,
        genreNames,
        year,
        coverArtPath,
        leadingSilenceMs,
        trailingSilenceMs,
        replayGainTrackDb,
        replayGainAlbumDb,
        dateAddedUtcMs,
        isMissing,
        lyricOffsetMs,
        hasNoCover,
        sectionKey,
        composer,
        publisher,
        copyright,
        isrc,
        upc,
        comment,
        isExplicit
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'songs';
  @override
  VerificationContext validateIntegrity(Insertable<SongRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('track_artist_id')) {
      context.handle(
          _trackArtistIdMeta,
          trackArtistId.isAcceptableOrUnknown(
              data['track_artist_id']!, _trackArtistIdMeta));
    } else if (isInserting) {
      context.missing(_trackArtistIdMeta);
    }
    if (data.containsKey('album_artist_id')) {
      context.handle(
          _albumArtistIdMeta,
          albumArtistId.isAcceptableOrUnknown(
              data['album_artist_id']!, _albumArtistIdMeta));
    }
    if (data.containsKey('album_id')) {
      context.handle(_albumIdMeta,
          albumId.isAcceptableOrUnknown(data['album_id']!, _albumIdMeta));
    }
    if (data.containsKey('track_number')) {
      context.handle(
          _trackNumberMeta,
          trackNumber.isAcceptableOrUnknown(
              data['track_number']!, _trackNumberMeta));
    }
    if (data.containsKey('track_total')) {
      context.handle(
          _trackTotalMeta,
          trackTotal.isAcceptableOrUnknown(
              data['track_total']!, _trackTotalMeta));
    }
    if (data.containsKey('disc_number')) {
      context.handle(
          _discNumberMeta,
          discNumber.isAcceptableOrUnknown(
              data['disc_number']!, _discNumberMeta));
    }
    if (data.containsKey('disc_total')) {
      context.handle(_discTotalMeta,
          discTotal.isAcceptableOrUnknown(data['disc_total']!, _discTotalMeta));
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
          _durationMsMeta,
          durationMs.isAcceptableOrUnknown(
              data['duration_ms']!, _durationMsMeta));
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(_filePathMeta,
          filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta));
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('file_size_bytes')) {
      context.handle(
          _fileSizeBytesMeta,
          fileSizeBytes.isAcceptableOrUnknown(
              data['file_size_bytes']!, _fileSizeBytesMeta));
    } else if (isInserting) {
      context.missing(_fileSizeBytesMeta);
    }
    if (data.containsKey('file_modified_utc_ms')) {
      context.handle(
          _fileModifiedUtcMsMeta,
          fileModifiedUtcMs.isAcceptableOrUnknown(
              data['file_modified_utc_ms']!, _fileModifiedUtcMsMeta));
    }
    if (data.containsKey('year')) {
      context.handle(
          _yearMeta, year.isAcceptableOrUnknown(data['year']!, _yearMeta));
    }
    if (data.containsKey('cover_art_path')) {
      context.handle(
          _coverArtPathMeta,
          coverArtPath.isAcceptableOrUnknown(
              data['cover_art_path']!, _coverArtPathMeta));
    }
    if (data.containsKey('leading_silence_ms')) {
      context.handle(
          _leadingSilenceMsMeta,
          leadingSilenceMs.isAcceptableOrUnknown(
              data['leading_silence_ms']!, _leadingSilenceMsMeta));
    }
    if (data.containsKey('trailing_silence_ms')) {
      context.handle(
          _trailingSilenceMsMeta,
          trailingSilenceMs.isAcceptableOrUnknown(
              data['trailing_silence_ms']!, _trailingSilenceMsMeta));
    }
    if (data.containsKey('replay_gain_track_db')) {
      context.handle(
          _replayGainTrackDbMeta,
          replayGainTrackDb.isAcceptableOrUnknown(
              data['replay_gain_track_db']!, _replayGainTrackDbMeta));
    }
    if (data.containsKey('replay_gain_album_db')) {
      context.handle(
          _replayGainAlbumDbMeta,
          replayGainAlbumDb.isAcceptableOrUnknown(
              data['replay_gain_album_db']!, _replayGainAlbumDbMeta));
    }
    if (data.containsKey('date_added_utc_ms')) {
      context.handle(
          _dateAddedUtcMsMeta,
          dateAddedUtcMs.isAcceptableOrUnknown(
              data['date_added_utc_ms']!, _dateAddedUtcMsMeta));
    } else if (isInserting) {
      context.missing(_dateAddedUtcMsMeta);
    }
    if (data.containsKey('is_missing')) {
      context.handle(_isMissingMeta,
          isMissing.isAcceptableOrUnknown(data['is_missing']!, _isMissingMeta));
    }
    if (data.containsKey('lyric_offset_ms')) {
      context.handle(
          _lyricOffsetMsMeta,
          lyricOffsetMs.isAcceptableOrUnknown(
              data['lyric_offset_ms']!, _lyricOffsetMsMeta));
    }
    if (data.containsKey('has_no_cover')) {
      context.handle(
          _hasNoCoverMeta,
          hasNoCover.isAcceptableOrUnknown(
              data['has_no_cover']!, _hasNoCoverMeta));
    }
    if (data.containsKey('section_key')) {
      context.handle(
          _sectionKeyMeta,
          sectionKey.isAcceptableOrUnknown(
              data['section_key']!, _sectionKeyMeta));
    }
    if (data.containsKey('composer')) {
      context.handle(_composerMeta,
          composer.isAcceptableOrUnknown(data['composer']!, _composerMeta));
    }
    if (data.containsKey('publisher')) {
      context.handle(_publisherMeta,
          publisher.isAcceptableOrUnknown(data['publisher']!, _publisherMeta));
    }
    if (data.containsKey('copyright')) {
      context.handle(_copyrightMeta,
          copyright.isAcceptableOrUnknown(data['copyright']!, _copyrightMeta));
    }
    if (data.containsKey('isrc')) {
      context.handle(
          _isrcMeta, isrc.isAcceptableOrUnknown(data['isrc']!, _isrcMeta));
    }
    if (data.containsKey('upc')) {
      context.handle(
          _upcMeta, upc.isAcceptableOrUnknown(data['upc']!, _upcMeta));
    }
    if (data.containsKey('comment')) {
      context.handle(_commentMeta,
          comment.isAcceptableOrUnknown(data['comment']!, _commentMeta));
    }
    if (data.containsKey('is_explicit')) {
      context.handle(
          _isExplicitMeta,
          isExplicit.isAcceptableOrUnknown(
              data['is_explicit']!, _isExplicitMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SongRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      trackArtistId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}track_artist_id'])!,
      albumArtistId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}album_artist_id']),
      albumId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}album_id']),
      trackNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}track_number']),
      trackTotal: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}track_total']),
      discNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}disc_number']),
      discTotal: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}disc_total']),
      durationMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_ms'])!,
      filePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}file_path'])!,
      format: $SongsTable.$converterformat.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}format'])!),
      fileSizeBytes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}file_size_bytes'])!,
      fileModifiedUtcMs: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}file_modified_utc_ms'])!,
      genreNames: $SongsTable.$convertergenreNames.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}genre_names'])!),
      year: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}year']),
      coverArtPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cover_art_path']),
      leadingSilenceMs: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}leading_silence_ms'])!,
      trailingSilenceMs: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}trailing_silence_ms'])!,
      replayGainTrackDb: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}replay_gain_track_db']),
      replayGainAlbumDb: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}replay_gain_album_db']),
      dateAddedUtcMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}date_added_utc_ms'])!,
      isMissing: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_missing'])!,
      lyricOffsetMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}lyric_offset_ms'])!,
      hasNoCover: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}has_no_cover'])!,
      sectionKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}section_key'])!,
      composer: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}composer']),
      publisher: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}publisher']),
      copyright: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}copyright']),
      isrc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}isrc']),
      upc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}upc']),
      comment: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}comment']),
      isExplicit: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_explicit']),
    );
  }

  @override
  $SongsTable createAlias(String alias) {
    return $SongsTable(attachedDatabase, alias);
  }

  static TypeConverter<AudioFormat, String> $converterformat =
      const AudioFormatConverter();
  static TypeConverter<List<String>, String> $convertergenreNames =
      const StringListConverter();
}

class SongRow extends DataClass implements Insertable<SongRow> {
  /// Stable, opaque identity for this song, assigned by SQLite as the
  /// table's rowid alias. Kept stable across rescans of the same
  /// `filePath`. Do not hard-delete rows from this table (mark missing
  /// files with [isMissing] instead so SQLite never recycles ids).
  final int id;
  final String title;
  final String trackArtistId;
  final String? albumArtistId;
  final String? albumId;
  final int? trackNumber;
  final int? trackTotal;
  final int? discNumber;
  final int? discTotal;
  final int durationMs;

  /// UNIQUE on purpose: the file path is the upsert key for the scanner.
  /// Renaming or moving a file produces a new row; the old row is marked
  /// [isMissing] during library refresh rather than deleted.
  final String filePath;
  final AudioFormat format;
  final int fileSizeBytes;
  final int fileModifiedUtcMs;
  final List<String> genreNames;
  final int? year;
  final String? coverArtPath;
  final int leadingSilenceMs;
  final int trailingSilenceMs;
  final double? replayGainTrackDb;
  final double? replayGainAlbumDb;
  final int dateAddedUtcMs;

  /// Soft-delete flag set when a previously indexed file is no longer found
  /// on `refresh()` (deleted, moved, renamed, excluded, or folder removed).
  /// Library queries filter `is_missing = 0`; a rescan finding the same
  /// `filePath` flips this back to `false`.
  final bool isMissing;
  final int lyricOffsetMs;
  final bool hasNoCover;
  final String sectionKey;
  final String? composer;
  final String? publisher;
  final String? copyright;
  final String? isrc;
  final String? upc;
  final String? comment;
  final bool? isExplicit;
  const SongRow(
      {required this.id,
      required this.title,
      required this.trackArtistId,
      this.albumArtistId,
      this.albumId,
      this.trackNumber,
      this.trackTotal,
      this.discNumber,
      this.discTotal,
      required this.durationMs,
      required this.filePath,
      required this.format,
      required this.fileSizeBytes,
      required this.fileModifiedUtcMs,
      required this.genreNames,
      this.year,
      this.coverArtPath,
      required this.leadingSilenceMs,
      required this.trailingSilenceMs,
      this.replayGainTrackDb,
      this.replayGainAlbumDb,
      required this.dateAddedUtcMs,
      required this.isMissing,
      required this.lyricOffsetMs,
      required this.hasNoCover,
      required this.sectionKey,
      this.composer,
      this.publisher,
      this.copyright,
      this.isrc,
      this.upc,
      this.comment,
      this.isExplicit});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['track_artist_id'] = Variable<String>(trackArtistId);
    if (!nullToAbsent || albumArtistId != null) {
      map['album_artist_id'] = Variable<String>(albumArtistId);
    }
    if (!nullToAbsent || albumId != null) {
      map['album_id'] = Variable<String>(albumId);
    }
    if (!nullToAbsent || trackNumber != null) {
      map['track_number'] = Variable<int>(trackNumber);
    }
    if (!nullToAbsent || trackTotal != null) {
      map['track_total'] = Variable<int>(trackTotal);
    }
    if (!nullToAbsent || discNumber != null) {
      map['disc_number'] = Variable<int>(discNumber);
    }
    if (!nullToAbsent || discTotal != null) {
      map['disc_total'] = Variable<int>(discTotal);
    }
    map['duration_ms'] = Variable<int>(durationMs);
    map['file_path'] = Variable<String>(filePath);
    {
      map['format'] =
          Variable<String>($SongsTable.$converterformat.toSql(format));
    }
    map['file_size_bytes'] = Variable<int>(fileSizeBytes);
    map['file_modified_utc_ms'] = Variable<int>(fileModifiedUtcMs);
    {
      map['genre_names'] =
          Variable<String>($SongsTable.$convertergenreNames.toSql(genreNames));
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    if (!nullToAbsent || coverArtPath != null) {
      map['cover_art_path'] = Variable<String>(coverArtPath);
    }
    map['leading_silence_ms'] = Variable<int>(leadingSilenceMs);
    map['trailing_silence_ms'] = Variable<int>(trailingSilenceMs);
    if (!nullToAbsent || replayGainTrackDb != null) {
      map['replay_gain_track_db'] = Variable<double>(replayGainTrackDb);
    }
    if (!nullToAbsent || replayGainAlbumDb != null) {
      map['replay_gain_album_db'] = Variable<double>(replayGainAlbumDb);
    }
    map['date_added_utc_ms'] = Variable<int>(dateAddedUtcMs);
    map['is_missing'] = Variable<bool>(isMissing);
    map['lyric_offset_ms'] = Variable<int>(lyricOffsetMs);
    map['has_no_cover'] = Variable<bool>(hasNoCover);
    map['section_key'] = Variable<String>(sectionKey);
    if (!nullToAbsent || composer != null) {
      map['composer'] = Variable<String>(composer);
    }
    if (!nullToAbsent || publisher != null) {
      map['publisher'] = Variable<String>(publisher);
    }
    if (!nullToAbsent || copyright != null) {
      map['copyright'] = Variable<String>(copyright);
    }
    if (!nullToAbsent || isrc != null) {
      map['isrc'] = Variable<String>(isrc);
    }
    if (!nullToAbsent || upc != null) {
      map['upc'] = Variable<String>(upc);
    }
    if (!nullToAbsent || comment != null) {
      map['comment'] = Variable<String>(comment);
    }
    if (!nullToAbsent || isExplicit != null) {
      map['is_explicit'] = Variable<bool>(isExplicit);
    }
    return map;
  }

  SongsCompanion toCompanion(bool nullToAbsent) {
    return SongsCompanion(
      id: Value(id),
      title: Value(title),
      trackArtistId: Value(trackArtistId),
      albumArtistId: albumArtistId == null && nullToAbsent
          ? const Value.absent()
          : Value(albumArtistId),
      albumId: albumId == null && nullToAbsent
          ? const Value.absent()
          : Value(albumId),
      trackNumber: trackNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(trackNumber),
      trackTotal: trackTotal == null && nullToAbsent
          ? const Value.absent()
          : Value(trackTotal),
      discNumber: discNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(discNumber),
      discTotal: discTotal == null && nullToAbsent
          ? const Value.absent()
          : Value(discTotal),
      durationMs: Value(durationMs),
      filePath: Value(filePath),
      format: Value(format),
      fileSizeBytes: Value(fileSizeBytes),
      fileModifiedUtcMs: Value(fileModifiedUtcMs),
      genreNames: Value(genreNames),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      coverArtPath: coverArtPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverArtPath),
      leadingSilenceMs: Value(leadingSilenceMs),
      trailingSilenceMs: Value(trailingSilenceMs),
      replayGainTrackDb: replayGainTrackDb == null && nullToAbsent
          ? const Value.absent()
          : Value(replayGainTrackDb),
      replayGainAlbumDb: replayGainAlbumDb == null && nullToAbsent
          ? const Value.absent()
          : Value(replayGainAlbumDb),
      dateAddedUtcMs: Value(dateAddedUtcMs),
      isMissing: Value(isMissing),
      lyricOffsetMs: Value(lyricOffsetMs),
      hasNoCover: Value(hasNoCover),
      sectionKey: Value(sectionKey),
      composer: composer == null && nullToAbsent
          ? const Value.absent()
          : Value(composer),
      publisher: publisher == null && nullToAbsent
          ? const Value.absent()
          : Value(publisher),
      copyright: copyright == null && nullToAbsent
          ? const Value.absent()
          : Value(copyright),
      isrc: isrc == null && nullToAbsent ? const Value.absent() : Value(isrc),
      upc: upc == null && nullToAbsent ? const Value.absent() : Value(upc),
      comment: comment == null && nullToAbsent
          ? const Value.absent()
          : Value(comment),
      isExplicit: isExplicit == null && nullToAbsent
          ? const Value.absent()
          : Value(isExplicit),
    );
  }

  factory SongRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongRow(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      trackArtistId: serializer.fromJson<String>(json['trackArtistId']),
      albumArtistId: serializer.fromJson<String?>(json['albumArtistId']),
      albumId: serializer.fromJson<String?>(json['albumId']),
      trackNumber: serializer.fromJson<int?>(json['trackNumber']),
      trackTotal: serializer.fromJson<int?>(json['trackTotal']),
      discNumber: serializer.fromJson<int?>(json['discNumber']),
      discTotal: serializer.fromJson<int?>(json['discTotal']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      filePath: serializer.fromJson<String>(json['filePath']),
      format: serializer.fromJson<AudioFormat>(json['format']),
      fileSizeBytes: serializer.fromJson<int>(json['fileSizeBytes']),
      fileModifiedUtcMs: serializer.fromJson<int>(json['fileModifiedUtcMs']),
      genreNames: serializer.fromJson<List<String>>(json['genreNames']),
      year: serializer.fromJson<int?>(json['year']),
      coverArtPath: serializer.fromJson<String?>(json['coverArtPath']),
      leadingSilenceMs: serializer.fromJson<int>(json['leadingSilenceMs']),
      trailingSilenceMs: serializer.fromJson<int>(json['trailingSilenceMs']),
      replayGainTrackDb:
          serializer.fromJson<double?>(json['replayGainTrackDb']),
      replayGainAlbumDb:
          serializer.fromJson<double?>(json['replayGainAlbumDb']),
      dateAddedUtcMs: serializer.fromJson<int>(json['dateAddedUtcMs']),
      isMissing: serializer.fromJson<bool>(json['isMissing']),
      lyricOffsetMs: serializer.fromJson<int>(json['lyricOffsetMs']),
      hasNoCover: serializer.fromJson<bool>(json['hasNoCover']),
      sectionKey: serializer.fromJson<String>(json['sectionKey']),
      composer: serializer.fromJson<String?>(json['composer']),
      publisher: serializer.fromJson<String?>(json['publisher']),
      copyright: serializer.fromJson<String?>(json['copyright']),
      isrc: serializer.fromJson<String?>(json['isrc']),
      upc: serializer.fromJson<String?>(json['upc']),
      comment: serializer.fromJson<String?>(json['comment']),
      isExplicit: serializer.fromJson<bool?>(json['isExplicit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'trackArtistId': serializer.toJson<String>(trackArtistId),
      'albumArtistId': serializer.toJson<String?>(albumArtistId),
      'albumId': serializer.toJson<String?>(albumId),
      'trackNumber': serializer.toJson<int?>(trackNumber),
      'trackTotal': serializer.toJson<int?>(trackTotal),
      'discNumber': serializer.toJson<int?>(discNumber),
      'discTotal': serializer.toJson<int?>(discTotal),
      'durationMs': serializer.toJson<int>(durationMs),
      'filePath': serializer.toJson<String>(filePath),
      'format': serializer.toJson<AudioFormat>(format),
      'fileSizeBytes': serializer.toJson<int>(fileSizeBytes),
      'fileModifiedUtcMs': serializer.toJson<int>(fileModifiedUtcMs),
      'genreNames': serializer.toJson<List<String>>(genreNames),
      'year': serializer.toJson<int?>(year),
      'coverArtPath': serializer.toJson<String?>(coverArtPath),
      'leadingSilenceMs': serializer.toJson<int>(leadingSilenceMs),
      'trailingSilenceMs': serializer.toJson<int>(trailingSilenceMs),
      'replayGainTrackDb': serializer.toJson<double?>(replayGainTrackDb),
      'replayGainAlbumDb': serializer.toJson<double?>(replayGainAlbumDb),
      'dateAddedUtcMs': serializer.toJson<int>(dateAddedUtcMs),
      'isMissing': serializer.toJson<bool>(isMissing),
      'lyricOffsetMs': serializer.toJson<int>(lyricOffsetMs),
      'hasNoCover': serializer.toJson<bool>(hasNoCover),
      'sectionKey': serializer.toJson<String>(sectionKey),
      'composer': serializer.toJson<String?>(composer),
      'publisher': serializer.toJson<String?>(publisher),
      'copyright': serializer.toJson<String?>(copyright),
      'isrc': serializer.toJson<String?>(isrc),
      'upc': serializer.toJson<String?>(upc),
      'comment': serializer.toJson<String?>(comment),
      'isExplicit': serializer.toJson<bool?>(isExplicit),
    };
  }

  SongRow copyWith(
          {int? id,
          String? title,
          String? trackArtistId,
          Value<String?> albumArtistId = const Value.absent(),
          Value<String?> albumId = const Value.absent(),
          Value<int?> trackNumber = const Value.absent(),
          Value<int?> trackTotal = const Value.absent(),
          Value<int?> discNumber = const Value.absent(),
          Value<int?> discTotal = const Value.absent(),
          int? durationMs,
          String? filePath,
          AudioFormat? format,
          int? fileSizeBytes,
          int? fileModifiedUtcMs,
          List<String>? genreNames,
          Value<int?> year = const Value.absent(),
          Value<String?> coverArtPath = const Value.absent(),
          int? leadingSilenceMs,
          int? trailingSilenceMs,
          Value<double?> replayGainTrackDb = const Value.absent(),
          Value<double?> replayGainAlbumDb = const Value.absent(),
          int? dateAddedUtcMs,
          bool? isMissing,
          int? lyricOffsetMs,
          bool? hasNoCover,
          String? sectionKey,
          Value<String?> composer = const Value.absent(),
          Value<String?> publisher = const Value.absent(),
          Value<String?> copyright = const Value.absent(),
          Value<String?> isrc = const Value.absent(),
          Value<String?> upc = const Value.absent(),
          Value<String?> comment = const Value.absent(),
          Value<bool?> isExplicit = const Value.absent()}) =>
      SongRow(
        id: id ?? this.id,
        title: title ?? this.title,
        trackArtistId: trackArtistId ?? this.trackArtistId,
        albumArtistId:
            albumArtistId.present ? albumArtistId.value : this.albumArtistId,
        albumId: albumId.present ? albumId.value : this.albumId,
        trackNumber: trackNumber.present ? trackNumber.value : this.trackNumber,
        trackTotal: trackTotal.present ? trackTotal.value : this.trackTotal,
        discNumber: discNumber.present ? discNumber.value : this.discNumber,
        discTotal: discTotal.present ? discTotal.value : this.discTotal,
        durationMs: durationMs ?? this.durationMs,
        filePath: filePath ?? this.filePath,
        format: format ?? this.format,
        fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
        fileModifiedUtcMs: fileModifiedUtcMs ?? this.fileModifiedUtcMs,
        genreNames: genreNames ?? this.genreNames,
        year: year.present ? year.value : this.year,
        coverArtPath:
            coverArtPath.present ? coverArtPath.value : this.coverArtPath,
        leadingSilenceMs: leadingSilenceMs ?? this.leadingSilenceMs,
        trailingSilenceMs: trailingSilenceMs ?? this.trailingSilenceMs,
        replayGainTrackDb: replayGainTrackDb.present
            ? replayGainTrackDb.value
            : this.replayGainTrackDb,
        replayGainAlbumDb: replayGainAlbumDb.present
            ? replayGainAlbumDb.value
            : this.replayGainAlbumDb,
        dateAddedUtcMs: dateAddedUtcMs ?? this.dateAddedUtcMs,
        isMissing: isMissing ?? this.isMissing,
        lyricOffsetMs: lyricOffsetMs ?? this.lyricOffsetMs,
        hasNoCover: hasNoCover ?? this.hasNoCover,
        sectionKey: sectionKey ?? this.sectionKey,
        composer: composer.present ? composer.value : this.composer,
        publisher: publisher.present ? publisher.value : this.publisher,
        copyright: copyright.present ? copyright.value : this.copyright,
        isrc: isrc.present ? isrc.value : this.isrc,
        upc: upc.present ? upc.value : this.upc,
        comment: comment.present ? comment.value : this.comment,
        isExplicit: isExplicit.present ? isExplicit.value : this.isExplicit,
      );
  SongRow copyWithCompanion(SongsCompanion data) {
    return SongRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      trackArtistId: data.trackArtistId.present
          ? data.trackArtistId.value
          : this.trackArtistId,
      albumArtistId: data.albumArtistId.present
          ? data.albumArtistId.value
          : this.albumArtistId,
      albumId: data.albumId.present ? data.albumId.value : this.albumId,
      trackNumber:
          data.trackNumber.present ? data.trackNumber.value : this.trackNumber,
      trackTotal:
          data.trackTotal.present ? data.trackTotal.value : this.trackTotal,
      discNumber:
          data.discNumber.present ? data.discNumber.value : this.discNumber,
      discTotal: data.discTotal.present ? data.discTotal.value : this.discTotal,
      durationMs:
          data.durationMs.present ? data.durationMs.value : this.durationMs,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      format: data.format.present ? data.format.value : this.format,
      fileSizeBytes: data.fileSizeBytes.present
          ? data.fileSizeBytes.value
          : this.fileSizeBytes,
      fileModifiedUtcMs: data.fileModifiedUtcMs.present
          ? data.fileModifiedUtcMs.value
          : this.fileModifiedUtcMs,
      genreNames:
          data.genreNames.present ? data.genreNames.value : this.genreNames,
      year: data.year.present ? data.year.value : this.year,
      coverArtPath: data.coverArtPath.present
          ? data.coverArtPath.value
          : this.coverArtPath,
      leadingSilenceMs: data.leadingSilenceMs.present
          ? data.leadingSilenceMs.value
          : this.leadingSilenceMs,
      trailingSilenceMs: data.trailingSilenceMs.present
          ? data.trailingSilenceMs.value
          : this.trailingSilenceMs,
      replayGainTrackDb: data.replayGainTrackDb.present
          ? data.replayGainTrackDb.value
          : this.replayGainTrackDb,
      replayGainAlbumDb: data.replayGainAlbumDb.present
          ? data.replayGainAlbumDb.value
          : this.replayGainAlbumDb,
      dateAddedUtcMs: data.dateAddedUtcMs.present
          ? data.dateAddedUtcMs.value
          : this.dateAddedUtcMs,
      isMissing: data.isMissing.present ? data.isMissing.value : this.isMissing,
      lyricOffsetMs: data.lyricOffsetMs.present
          ? data.lyricOffsetMs.value
          : this.lyricOffsetMs,
      hasNoCover:
          data.hasNoCover.present ? data.hasNoCover.value : this.hasNoCover,
      sectionKey:
          data.sectionKey.present ? data.sectionKey.value : this.sectionKey,
      composer: data.composer.present ? data.composer.value : this.composer,
      publisher: data.publisher.present ? data.publisher.value : this.publisher,
      copyright: data.copyright.present ? data.copyright.value : this.copyright,
      isrc: data.isrc.present ? data.isrc.value : this.isrc,
      upc: data.upc.present ? data.upc.value : this.upc,
      comment: data.comment.present ? data.comment.value : this.comment,
      isExplicit:
          data.isExplicit.present ? data.isExplicit.value : this.isExplicit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('trackArtistId: $trackArtistId, ')
          ..write('albumArtistId: $albumArtistId, ')
          ..write('albumId: $albumId, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('trackTotal: $trackTotal, ')
          ..write('discNumber: $discNumber, ')
          ..write('discTotal: $discTotal, ')
          ..write('durationMs: $durationMs, ')
          ..write('filePath: $filePath, ')
          ..write('format: $format, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('fileModifiedUtcMs: $fileModifiedUtcMs, ')
          ..write('genreNames: $genreNames, ')
          ..write('year: $year, ')
          ..write('coverArtPath: $coverArtPath, ')
          ..write('leadingSilenceMs: $leadingSilenceMs, ')
          ..write('trailingSilenceMs: $trailingSilenceMs, ')
          ..write('replayGainTrackDb: $replayGainTrackDb, ')
          ..write('replayGainAlbumDb: $replayGainAlbumDb, ')
          ..write('dateAddedUtcMs: $dateAddedUtcMs, ')
          ..write('isMissing: $isMissing, ')
          ..write('lyricOffsetMs: $lyricOffsetMs, ')
          ..write('hasNoCover: $hasNoCover, ')
          ..write('sectionKey: $sectionKey, ')
          ..write('composer: $composer, ')
          ..write('publisher: $publisher, ')
          ..write('copyright: $copyright, ')
          ..write('isrc: $isrc, ')
          ..write('upc: $upc, ')
          ..write('comment: $comment, ')
          ..write('isExplicit: $isExplicit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        title,
        trackArtistId,
        albumArtistId,
        albumId,
        trackNumber,
        trackTotal,
        discNumber,
        discTotal,
        durationMs,
        filePath,
        format,
        fileSizeBytes,
        fileModifiedUtcMs,
        genreNames,
        year,
        coverArtPath,
        leadingSilenceMs,
        trailingSilenceMs,
        replayGainTrackDb,
        replayGainAlbumDb,
        dateAddedUtcMs,
        isMissing,
        lyricOffsetMs,
        hasNoCover,
        sectionKey,
        composer,
        publisher,
        copyright,
        isrc,
        upc,
        comment,
        isExplicit
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.trackArtistId == this.trackArtistId &&
          other.albumArtistId == this.albumArtistId &&
          other.albumId == this.albumId &&
          other.trackNumber == this.trackNumber &&
          other.trackTotal == this.trackTotal &&
          other.discNumber == this.discNumber &&
          other.discTotal == this.discTotal &&
          other.durationMs == this.durationMs &&
          other.filePath == this.filePath &&
          other.format == this.format &&
          other.fileSizeBytes == this.fileSizeBytes &&
          other.fileModifiedUtcMs == this.fileModifiedUtcMs &&
          other.genreNames == this.genreNames &&
          other.year == this.year &&
          other.coverArtPath == this.coverArtPath &&
          other.leadingSilenceMs == this.leadingSilenceMs &&
          other.trailingSilenceMs == this.trailingSilenceMs &&
          other.replayGainTrackDb == this.replayGainTrackDb &&
          other.replayGainAlbumDb == this.replayGainAlbumDb &&
          other.dateAddedUtcMs == this.dateAddedUtcMs &&
          other.isMissing == this.isMissing &&
          other.lyricOffsetMs == this.lyricOffsetMs &&
          other.hasNoCover == this.hasNoCover &&
          other.sectionKey == this.sectionKey &&
          other.composer == this.composer &&
          other.publisher == this.publisher &&
          other.copyright == this.copyright &&
          other.isrc == this.isrc &&
          other.upc == this.upc &&
          other.comment == this.comment &&
          other.isExplicit == this.isExplicit);
}

class SongsCompanion extends UpdateCompanion<SongRow> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> trackArtistId;
  final Value<String?> albumArtistId;
  final Value<String?> albumId;
  final Value<int?> trackNumber;
  final Value<int?> trackTotal;
  final Value<int?> discNumber;
  final Value<int?> discTotal;
  final Value<int> durationMs;
  final Value<String> filePath;
  final Value<AudioFormat> format;
  final Value<int> fileSizeBytes;
  final Value<int> fileModifiedUtcMs;
  final Value<List<String>> genreNames;
  final Value<int?> year;
  final Value<String?> coverArtPath;
  final Value<int> leadingSilenceMs;
  final Value<int> trailingSilenceMs;
  final Value<double?> replayGainTrackDb;
  final Value<double?> replayGainAlbumDb;
  final Value<int> dateAddedUtcMs;
  final Value<bool> isMissing;
  final Value<int> lyricOffsetMs;
  final Value<bool> hasNoCover;
  final Value<String> sectionKey;
  final Value<String?> composer;
  final Value<String?> publisher;
  final Value<String?> copyright;
  final Value<String?> isrc;
  final Value<String?> upc;
  final Value<String?> comment;
  final Value<bool?> isExplicit;
  const SongsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.trackArtistId = const Value.absent(),
    this.albumArtistId = const Value.absent(),
    this.albumId = const Value.absent(),
    this.trackNumber = const Value.absent(),
    this.trackTotal = const Value.absent(),
    this.discNumber = const Value.absent(),
    this.discTotal = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.filePath = const Value.absent(),
    this.format = const Value.absent(),
    this.fileSizeBytes = const Value.absent(),
    this.fileModifiedUtcMs = const Value.absent(),
    this.genreNames = const Value.absent(),
    this.year = const Value.absent(),
    this.coverArtPath = const Value.absent(),
    this.leadingSilenceMs = const Value.absent(),
    this.trailingSilenceMs = const Value.absent(),
    this.replayGainTrackDb = const Value.absent(),
    this.replayGainAlbumDb = const Value.absent(),
    this.dateAddedUtcMs = const Value.absent(),
    this.isMissing = const Value.absent(),
    this.lyricOffsetMs = const Value.absent(),
    this.hasNoCover = const Value.absent(),
    this.sectionKey = const Value.absent(),
    this.composer = const Value.absent(),
    this.publisher = const Value.absent(),
    this.copyright = const Value.absent(),
    this.isrc = const Value.absent(),
    this.upc = const Value.absent(),
    this.comment = const Value.absent(),
    this.isExplicit = const Value.absent(),
  });
  SongsCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required String trackArtistId,
    this.albumArtistId = const Value.absent(),
    this.albumId = const Value.absent(),
    this.trackNumber = const Value.absent(),
    this.trackTotal = const Value.absent(),
    this.discNumber = const Value.absent(),
    this.discTotal = const Value.absent(),
    required int durationMs,
    required String filePath,
    required AudioFormat format,
    required int fileSizeBytes,
    this.fileModifiedUtcMs = const Value.absent(),
    required List<String> genreNames,
    this.year = const Value.absent(),
    this.coverArtPath = const Value.absent(),
    this.leadingSilenceMs = const Value.absent(),
    this.trailingSilenceMs = const Value.absent(),
    this.replayGainTrackDb = const Value.absent(),
    this.replayGainAlbumDb = const Value.absent(),
    required int dateAddedUtcMs,
    this.isMissing = const Value.absent(),
    this.lyricOffsetMs = const Value.absent(),
    this.hasNoCover = const Value.absent(),
    this.sectionKey = const Value.absent(),
    this.composer = const Value.absent(),
    this.publisher = const Value.absent(),
    this.copyright = const Value.absent(),
    this.isrc = const Value.absent(),
    this.upc = const Value.absent(),
    this.comment = const Value.absent(),
    this.isExplicit = const Value.absent(),
  })  : title = Value(title),
        trackArtistId = Value(trackArtistId),
        durationMs = Value(durationMs),
        filePath = Value(filePath),
        format = Value(format),
        fileSizeBytes = Value(fileSizeBytes),
        genreNames = Value(genreNames),
        dateAddedUtcMs = Value(dateAddedUtcMs);
  static Insertable<SongRow> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? trackArtistId,
    Expression<String>? albumArtistId,
    Expression<String>? albumId,
    Expression<int>? trackNumber,
    Expression<int>? trackTotal,
    Expression<int>? discNumber,
    Expression<int>? discTotal,
    Expression<int>? durationMs,
    Expression<String>? filePath,
    Expression<String>? format,
    Expression<int>? fileSizeBytes,
    Expression<int>? fileModifiedUtcMs,
    Expression<String>? genreNames,
    Expression<int>? year,
    Expression<String>? coverArtPath,
    Expression<int>? leadingSilenceMs,
    Expression<int>? trailingSilenceMs,
    Expression<double>? replayGainTrackDb,
    Expression<double>? replayGainAlbumDb,
    Expression<int>? dateAddedUtcMs,
    Expression<bool>? isMissing,
    Expression<int>? lyricOffsetMs,
    Expression<bool>? hasNoCover,
    Expression<String>? sectionKey,
    Expression<String>? composer,
    Expression<String>? publisher,
    Expression<String>? copyright,
    Expression<String>? isrc,
    Expression<String>? upc,
    Expression<String>? comment,
    Expression<bool>? isExplicit,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (trackArtistId != null) 'track_artist_id': trackArtistId,
      if (albumArtistId != null) 'album_artist_id': albumArtistId,
      if (albumId != null) 'album_id': albumId,
      if (trackNumber != null) 'track_number': trackNumber,
      if (trackTotal != null) 'track_total': trackTotal,
      if (discNumber != null) 'disc_number': discNumber,
      if (discTotal != null) 'disc_total': discTotal,
      if (durationMs != null) 'duration_ms': durationMs,
      if (filePath != null) 'file_path': filePath,
      if (format != null) 'format': format,
      if (fileSizeBytes != null) 'file_size_bytes': fileSizeBytes,
      if (fileModifiedUtcMs != null) 'file_modified_utc_ms': fileModifiedUtcMs,
      if (genreNames != null) 'genre_names': genreNames,
      if (year != null) 'year': year,
      if (coverArtPath != null) 'cover_art_path': coverArtPath,
      if (leadingSilenceMs != null) 'leading_silence_ms': leadingSilenceMs,
      if (trailingSilenceMs != null) 'trailing_silence_ms': trailingSilenceMs,
      if (replayGainTrackDb != null) 'replay_gain_track_db': replayGainTrackDb,
      if (replayGainAlbumDb != null) 'replay_gain_album_db': replayGainAlbumDb,
      if (dateAddedUtcMs != null) 'date_added_utc_ms': dateAddedUtcMs,
      if (isMissing != null) 'is_missing': isMissing,
      if (lyricOffsetMs != null) 'lyric_offset_ms': lyricOffsetMs,
      if (hasNoCover != null) 'has_no_cover': hasNoCover,
      if (sectionKey != null) 'section_key': sectionKey,
      if (composer != null) 'composer': composer,
      if (publisher != null) 'publisher': publisher,
      if (copyright != null) 'copyright': copyright,
      if (isrc != null) 'isrc': isrc,
      if (upc != null) 'upc': upc,
      if (comment != null) 'comment': comment,
      if (isExplicit != null) 'is_explicit': isExplicit,
    });
  }

  SongsCompanion copyWith(
      {Value<int>? id,
      Value<String>? title,
      Value<String>? trackArtistId,
      Value<String?>? albumArtistId,
      Value<String?>? albumId,
      Value<int?>? trackNumber,
      Value<int?>? trackTotal,
      Value<int?>? discNumber,
      Value<int?>? discTotal,
      Value<int>? durationMs,
      Value<String>? filePath,
      Value<AudioFormat>? format,
      Value<int>? fileSizeBytes,
      Value<int>? fileModifiedUtcMs,
      Value<List<String>>? genreNames,
      Value<int?>? year,
      Value<String?>? coverArtPath,
      Value<int>? leadingSilenceMs,
      Value<int>? trailingSilenceMs,
      Value<double?>? replayGainTrackDb,
      Value<double?>? replayGainAlbumDb,
      Value<int>? dateAddedUtcMs,
      Value<bool>? isMissing,
      Value<int>? lyricOffsetMs,
      Value<bool>? hasNoCover,
      Value<String>? sectionKey,
      Value<String?>? composer,
      Value<String?>? publisher,
      Value<String?>? copyright,
      Value<String?>? isrc,
      Value<String?>? upc,
      Value<String?>? comment,
      Value<bool?>? isExplicit}) {
    return SongsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      trackArtistId: trackArtistId ?? this.trackArtistId,
      albumArtistId: albumArtistId ?? this.albumArtistId,
      albumId: albumId ?? this.albumId,
      trackNumber: trackNumber ?? this.trackNumber,
      trackTotal: trackTotal ?? this.trackTotal,
      discNumber: discNumber ?? this.discNumber,
      discTotal: discTotal ?? this.discTotal,
      durationMs: durationMs ?? this.durationMs,
      filePath: filePath ?? this.filePath,
      format: format ?? this.format,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      fileModifiedUtcMs: fileModifiedUtcMs ?? this.fileModifiedUtcMs,
      genreNames: genreNames ?? this.genreNames,
      year: year ?? this.year,
      coverArtPath: coverArtPath ?? this.coverArtPath,
      leadingSilenceMs: leadingSilenceMs ?? this.leadingSilenceMs,
      trailingSilenceMs: trailingSilenceMs ?? this.trailingSilenceMs,
      replayGainTrackDb: replayGainTrackDb ?? this.replayGainTrackDb,
      replayGainAlbumDb: replayGainAlbumDb ?? this.replayGainAlbumDb,
      dateAddedUtcMs: dateAddedUtcMs ?? this.dateAddedUtcMs,
      isMissing: isMissing ?? this.isMissing,
      lyricOffsetMs: lyricOffsetMs ?? this.lyricOffsetMs,
      hasNoCover: hasNoCover ?? this.hasNoCover,
      sectionKey: sectionKey ?? this.sectionKey,
      composer: composer ?? this.composer,
      publisher: publisher ?? this.publisher,
      copyright: copyright ?? this.copyright,
      isrc: isrc ?? this.isrc,
      upc: upc ?? this.upc,
      comment: comment ?? this.comment,
      isExplicit: isExplicit ?? this.isExplicit,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (trackArtistId.present) {
      map['track_artist_id'] = Variable<String>(trackArtistId.value);
    }
    if (albumArtistId.present) {
      map['album_artist_id'] = Variable<String>(albumArtistId.value);
    }
    if (albumId.present) {
      map['album_id'] = Variable<String>(albumId.value);
    }
    if (trackNumber.present) {
      map['track_number'] = Variable<int>(trackNumber.value);
    }
    if (trackTotal.present) {
      map['track_total'] = Variable<int>(trackTotal.value);
    }
    if (discNumber.present) {
      map['disc_number'] = Variable<int>(discNumber.value);
    }
    if (discTotal.present) {
      map['disc_total'] = Variable<int>(discTotal.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (format.present) {
      map['format'] =
          Variable<String>($SongsTable.$converterformat.toSql(format.value));
    }
    if (fileSizeBytes.present) {
      map['file_size_bytes'] = Variable<int>(fileSizeBytes.value);
    }
    if (fileModifiedUtcMs.present) {
      map['file_modified_utc_ms'] = Variable<int>(fileModifiedUtcMs.value);
    }
    if (genreNames.present) {
      map['genre_names'] = Variable<String>(
          $SongsTable.$convertergenreNames.toSql(genreNames.value));
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (coverArtPath.present) {
      map['cover_art_path'] = Variable<String>(coverArtPath.value);
    }
    if (leadingSilenceMs.present) {
      map['leading_silence_ms'] = Variable<int>(leadingSilenceMs.value);
    }
    if (trailingSilenceMs.present) {
      map['trailing_silence_ms'] = Variable<int>(trailingSilenceMs.value);
    }
    if (replayGainTrackDb.present) {
      map['replay_gain_track_db'] = Variable<double>(replayGainTrackDb.value);
    }
    if (replayGainAlbumDb.present) {
      map['replay_gain_album_db'] = Variable<double>(replayGainAlbumDb.value);
    }
    if (dateAddedUtcMs.present) {
      map['date_added_utc_ms'] = Variable<int>(dateAddedUtcMs.value);
    }
    if (isMissing.present) {
      map['is_missing'] = Variable<bool>(isMissing.value);
    }
    if (lyricOffsetMs.present) {
      map['lyric_offset_ms'] = Variable<int>(lyricOffsetMs.value);
    }
    if (hasNoCover.present) {
      map['has_no_cover'] = Variable<bool>(hasNoCover.value);
    }
    if (sectionKey.present) {
      map['section_key'] = Variable<String>(sectionKey.value);
    }
    if (composer.present) {
      map['composer'] = Variable<String>(composer.value);
    }
    if (publisher.present) {
      map['publisher'] = Variable<String>(publisher.value);
    }
    if (copyright.present) {
      map['copyright'] = Variable<String>(copyright.value);
    }
    if (isrc.present) {
      map['isrc'] = Variable<String>(isrc.value);
    }
    if (upc.present) {
      map['upc'] = Variable<String>(upc.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (isExplicit.present) {
      map['is_explicit'] = Variable<bool>(isExplicit.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('trackArtistId: $trackArtistId, ')
          ..write('albumArtistId: $albumArtistId, ')
          ..write('albumId: $albumId, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('trackTotal: $trackTotal, ')
          ..write('discNumber: $discNumber, ')
          ..write('discTotal: $discTotal, ')
          ..write('durationMs: $durationMs, ')
          ..write('filePath: $filePath, ')
          ..write('format: $format, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('fileModifiedUtcMs: $fileModifiedUtcMs, ')
          ..write('genreNames: $genreNames, ')
          ..write('year: $year, ')
          ..write('coverArtPath: $coverArtPath, ')
          ..write('leadingSilenceMs: $leadingSilenceMs, ')
          ..write('trailingSilenceMs: $trailingSilenceMs, ')
          ..write('replayGainTrackDb: $replayGainTrackDb, ')
          ..write('replayGainAlbumDb: $replayGainAlbumDb, ')
          ..write('dateAddedUtcMs: $dateAddedUtcMs, ')
          ..write('isMissing: $isMissing, ')
          ..write('lyricOffsetMs: $lyricOffsetMs, ')
          ..write('hasNoCover: $hasNoCover, ')
          ..write('sectionKey: $sectionKey, ')
          ..write('composer: $composer, ')
          ..write('publisher: $publisher, ')
          ..write('copyright: $copyright, ')
          ..write('isrc: $isrc, ')
          ..write('upc: $upc, ')
          ..write('comment: $comment, ')
          ..write('isExplicit: $isExplicit')
          ..write(')'))
        .toString();
  }
}

class $PlaybackQueuesTable extends PlaybackQueues
    with TableInfo<$PlaybackQueuesTable, PlaybackQueueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackQueuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _currentIndexMeta =
      const VerificationMeta('currentIndex');
  @override
  late final GeneratedColumn<int> currentIndex = GeneratedColumn<int>(
      'current_index', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<RepeatMode, String> repeatMode =
      GeneratedColumn<String>('repeat_mode', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<RepeatMode>($PlaybackQueuesTable.$converterrepeatMode);
  @override
  late final GeneratedColumnWithTypeConverter<QueueSource, String> source =
      GeneratedColumn<String>('source', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<QueueSource>($PlaybackQueuesTable.$convertersource);
  static const VerificationMeta _shuffleEnabledMeta =
      const VerificationMeta('shuffleEnabled');
  @override
  late final GeneratedColumn<bool> shuffleEnabled = GeneratedColumn<bool>(
      'shuffle_enabled', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("shuffle_enabled" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _preShuffleCurrentIndexMeta =
      const VerificationMeta('preShuffleCurrentIndex');
  @override
  late final GeneratedColumn<int> preShuffleCurrentIndex = GeneratedColumn<int>(
      'pre_shuffle_current_index', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _positionMsMeta =
      const VerificationMeta('positionMs');
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
      'position_ms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isLockedMeta =
      const VerificationMeta('isLocked');
  @override
  late final GeneratedColumn<bool> isLocked = GeneratedColumn<bool>(
      'is_locked', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_locked" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _allowDuplicatesMeta =
      const VerificationMeta('allowDuplicates');
  @override
  late final GeneratedColumn<bool> allowDuplicates = GeneratedColumn<bool>(
      'allow_duplicates', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("allow_duplicates" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _albumStraightThroughMeta =
      const VerificationMeta('albumStraightThrough');
  @override
  late final GeneratedColumn<bool> albumStraightThrough = GeneratedColumn<bool>(
      'album_straight_through', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("album_straight_through" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _autoplayEnabledMeta =
      const VerificationMeta('autoplayEnabled');
  @override
  late final GeneratedColumn<bool> autoplayEnabled = GeneratedColumn<bool>(
      'autoplay_enabled', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("autoplay_enabled" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  late final GeneratedColumnWithTypeConverter<QueueTransitionRule, String>
      transitionRule = GeneratedColumn<String>(
              'transition_rule', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('inheritGlobal'))
          .withConverter<QueueTransitionRule>(
              $PlaybackQueuesTable.$convertertransitionRule);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        currentIndex,
        repeatMode,
        source,
        shuffleEnabled,
        preShuffleCurrentIndex,
        positionMs,
        name,
        isLocked,
        allowDuplicates,
        albumStraightThrough,
        autoplayEnabled,
        transitionRule
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_queues';
  @override
  VerificationContext validateIntegrity(Insertable<PlaybackQueueRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('current_index')) {
      context.handle(
          _currentIndexMeta,
          currentIndex.isAcceptableOrUnknown(
              data['current_index']!, _currentIndexMeta));
    } else if (isInserting) {
      context.missing(_currentIndexMeta);
    }
    if (data.containsKey('shuffle_enabled')) {
      context.handle(
          _shuffleEnabledMeta,
          shuffleEnabled.isAcceptableOrUnknown(
              data['shuffle_enabled']!, _shuffleEnabledMeta));
    }
    if (data.containsKey('pre_shuffle_current_index')) {
      context.handle(
          _preShuffleCurrentIndexMeta,
          preShuffleCurrentIndex.isAcceptableOrUnknown(
              data['pre_shuffle_current_index']!, _preShuffleCurrentIndexMeta));
    }
    if (data.containsKey('position_ms')) {
      context.handle(
          _positionMsMeta,
          positionMs.isAcceptableOrUnknown(
              data['position_ms']!, _positionMsMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    }
    if (data.containsKey('is_locked')) {
      context.handle(_isLockedMeta,
          isLocked.isAcceptableOrUnknown(data['is_locked']!, _isLockedMeta));
    }
    if (data.containsKey('allow_duplicates')) {
      context.handle(
          _allowDuplicatesMeta,
          allowDuplicates.isAcceptableOrUnknown(
              data['allow_duplicates']!, _allowDuplicatesMeta));
    }
    if (data.containsKey('album_straight_through')) {
      context.handle(
          _albumStraightThroughMeta,
          albumStraightThrough.isAcceptableOrUnknown(
              data['album_straight_through']!, _albumStraightThroughMeta));
    }
    if (data.containsKey('autoplay_enabled')) {
      context.handle(
          _autoplayEnabledMeta,
          autoplayEnabled.isAcceptableOrUnknown(
              data['autoplay_enabled']!, _autoplayEnabledMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaybackQueueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaybackQueueRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      currentIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}current_index'])!,
      repeatMode: $PlaybackQueuesTable.$converterrepeatMode.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}repeat_mode'])!),
      source: $PlaybackQueuesTable.$convertersource.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!),
      shuffleEnabled: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}shuffle_enabled'])!,
      preShuffleCurrentIndex: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}pre_shuffle_current_index']),
      positionMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position_ms'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name']),
      isLocked: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_locked'])!,
      allowDuplicates: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}allow_duplicates'])!,
      albumStraightThrough: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}album_straight_through'])!,
      autoplayEnabled: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}autoplay_enabled'])!,
      transitionRule: $PlaybackQueuesTable.$convertertransitionRule.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}transition_rule'])!),
    );
  }

  @override
  $PlaybackQueuesTable createAlias(String alias) {
    return $PlaybackQueuesTable(attachedDatabase, alias);
  }

  static TypeConverter<RepeatMode, String> $converterrepeatMode =
      const RepeatModeConverter();
  static TypeConverter<QueueSource, String> $convertersource =
      const QueueSourceConverter();
  static TypeConverter<QueueTransitionRule, String> $convertertransitionRule =
      const QueueTransitionRuleConverter();
}

class PlaybackQueueRow extends DataClass
    implements Insertable<PlaybackQueueRow> {
  final String id;
  final int currentIndex;
  final RepeatMode repeatMode;
  final QueueSource source;
  final bool shuffleEnabled;
  final int? preShuffleCurrentIndex;
  final int positionMs;
  final String? name;
  final bool isLocked;
  final bool allowDuplicates;
  final bool albumStraightThrough;
  final bool autoplayEnabled;
  final QueueTransitionRule transitionRule;
  const PlaybackQueueRow(
      {required this.id,
      required this.currentIndex,
      required this.repeatMode,
      required this.source,
      required this.shuffleEnabled,
      this.preShuffleCurrentIndex,
      required this.positionMs,
      this.name,
      required this.isLocked,
      required this.allowDuplicates,
      required this.albumStraightThrough,
      required this.autoplayEnabled,
      required this.transitionRule});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['current_index'] = Variable<int>(currentIndex);
    {
      map['repeat_mode'] = Variable<String>(
          $PlaybackQueuesTable.$converterrepeatMode.toSql(repeatMode));
    }
    {
      map['source'] =
          Variable<String>($PlaybackQueuesTable.$convertersource.toSql(source));
    }
    map['shuffle_enabled'] = Variable<bool>(shuffleEnabled);
    if (!nullToAbsent || preShuffleCurrentIndex != null) {
      map['pre_shuffle_current_index'] = Variable<int>(preShuffleCurrentIndex);
    }
    map['position_ms'] = Variable<int>(positionMs);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['is_locked'] = Variable<bool>(isLocked);
    map['allow_duplicates'] = Variable<bool>(allowDuplicates);
    map['album_straight_through'] = Variable<bool>(albumStraightThrough);
    map['autoplay_enabled'] = Variable<bool>(autoplayEnabled);
    {
      map['transition_rule'] = Variable<String>(
          $PlaybackQueuesTable.$convertertransitionRule.toSql(transitionRule));
    }
    return map;
  }

  PlaybackQueuesCompanion toCompanion(bool nullToAbsent) {
    return PlaybackQueuesCompanion(
      id: Value(id),
      currentIndex: Value(currentIndex),
      repeatMode: Value(repeatMode),
      source: Value(source),
      shuffleEnabled: Value(shuffleEnabled),
      preShuffleCurrentIndex: preShuffleCurrentIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(preShuffleCurrentIndex),
      positionMs: Value(positionMs),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      isLocked: Value(isLocked),
      allowDuplicates: Value(allowDuplicates),
      albumStraightThrough: Value(albumStraightThrough),
      autoplayEnabled: Value(autoplayEnabled),
      transitionRule: Value(transitionRule),
    );
  }

  factory PlaybackQueueRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaybackQueueRow(
      id: serializer.fromJson<String>(json['id']),
      currentIndex: serializer.fromJson<int>(json['currentIndex']),
      repeatMode: serializer.fromJson<RepeatMode>(json['repeatMode']),
      source: serializer.fromJson<QueueSource>(json['source']),
      shuffleEnabled: serializer.fromJson<bool>(json['shuffleEnabled']),
      preShuffleCurrentIndex:
          serializer.fromJson<int?>(json['preShuffleCurrentIndex']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      name: serializer.fromJson<String?>(json['name']),
      isLocked: serializer.fromJson<bool>(json['isLocked']),
      allowDuplicates: serializer.fromJson<bool>(json['allowDuplicates']),
      albumStraightThrough:
          serializer.fromJson<bool>(json['albumStraightThrough']),
      autoplayEnabled: serializer.fromJson<bool>(json['autoplayEnabled']),
      transitionRule:
          serializer.fromJson<QueueTransitionRule>(json['transitionRule']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'currentIndex': serializer.toJson<int>(currentIndex),
      'repeatMode': serializer.toJson<RepeatMode>(repeatMode),
      'source': serializer.toJson<QueueSource>(source),
      'shuffleEnabled': serializer.toJson<bool>(shuffleEnabled),
      'preShuffleCurrentIndex': serializer.toJson<int?>(preShuffleCurrentIndex),
      'positionMs': serializer.toJson<int>(positionMs),
      'name': serializer.toJson<String?>(name),
      'isLocked': serializer.toJson<bool>(isLocked),
      'allowDuplicates': serializer.toJson<bool>(allowDuplicates),
      'albumStraightThrough': serializer.toJson<bool>(albumStraightThrough),
      'autoplayEnabled': serializer.toJson<bool>(autoplayEnabled),
      'transitionRule': serializer.toJson<QueueTransitionRule>(transitionRule),
    };
  }

  PlaybackQueueRow copyWith(
          {String? id,
          int? currentIndex,
          RepeatMode? repeatMode,
          QueueSource? source,
          bool? shuffleEnabled,
          Value<int?> preShuffleCurrentIndex = const Value.absent(),
          int? positionMs,
          Value<String?> name = const Value.absent(),
          bool? isLocked,
          bool? allowDuplicates,
          bool? albumStraightThrough,
          bool? autoplayEnabled,
          QueueTransitionRule? transitionRule}) =>
      PlaybackQueueRow(
        id: id ?? this.id,
        currentIndex: currentIndex ?? this.currentIndex,
        repeatMode: repeatMode ?? this.repeatMode,
        source: source ?? this.source,
        shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
        preShuffleCurrentIndex: preShuffleCurrentIndex.present
            ? preShuffleCurrentIndex.value
            : this.preShuffleCurrentIndex,
        positionMs: positionMs ?? this.positionMs,
        name: name.present ? name.value : this.name,
        isLocked: isLocked ?? this.isLocked,
        allowDuplicates: allowDuplicates ?? this.allowDuplicates,
        albumStraightThrough: albumStraightThrough ?? this.albumStraightThrough,
        autoplayEnabled: autoplayEnabled ?? this.autoplayEnabled,
        transitionRule: transitionRule ?? this.transitionRule,
      );
  PlaybackQueueRow copyWithCompanion(PlaybackQueuesCompanion data) {
    return PlaybackQueueRow(
      id: data.id.present ? data.id.value : this.id,
      currentIndex: data.currentIndex.present
          ? data.currentIndex.value
          : this.currentIndex,
      repeatMode:
          data.repeatMode.present ? data.repeatMode.value : this.repeatMode,
      source: data.source.present ? data.source.value : this.source,
      shuffleEnabled: data.shuffleEnabled.present
          ? data.shuffleEnabled.value
          : this.shuffleEnabled,
      preShuffleCurrentIndex: data.preShuffleCurrentIndex.present
          ? data.preShuffleCurrentIndex.value
          : this.preShuffleCurrentIndex,
      positionMs:
          data.positionMs.present ? data.positionMs.value : this.positionMs,
      name: data.name.present ? data.name.value : this.name,
      isLocked: data.isLocked.present ? data.isLocked.value : this.isLocked,
      allowDuplicates: data.allowDuplicates.present
          ? data.allowDuplicates.value
          : this.allowDuplicates,
      albumStraightThrough: data.albumStraightThrough.present
          ? data.albumStraightThrough.value
          : this.albumStraightThrough,
      autoplayEnabled: data.autoplayEnabled.present
          ? data.autoplayEnabled.value
          : this.autoplayEnabled,
      transitionRule: data.transitionRule.present
          ? data.transitionRule.value
          : this.transitionRule,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackQueueRow(')
          ..write('id: $id, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('repeatMode: $repeatMode, ')
          ..write('source: $source, ')
          ..write('shuffleEnabled: $shuffleEnabled, ')
          ..write('preShuffleCurrentIndex: $preShuffleCurrentIndex, ')
          ..write('positionMs: $positionMs, ')
          ..write('name: $name, ')
          ..write('isLocked: $isLocked, ')
          ..write('allowDuplicates: $allowDuplicates, ')
          ..write('albumStraightThrough: $albumStraightThrough, ')
          ..write('autoplayEnabled: $autoplayEnabled, ')
          ..write('transitionRule: $transitionRule')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      currentIndex,
      repeatMode,
      source,
      shuffleEnabled,
      preShuffleCurrentIndex,
      positionMs,
      name,
      isLocked,
      allowDuplicates,
      albumStraightThrough,
      autoplayEnabled,
      transitionRule);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackQueueRow &&
          other.id == this.id &&
          other.currentIndex == this.currentIndex &&
          other.repeatMode == this.repeatMode &&
          other.source == this.source &&
          other.shuffleEnabled == this.shuffleEnabled &&
          other.preShuffleCurrentIndex == this.preShuffleCurrentIndex &&
          other.positionMs == this.positionMs &&
          other.name == this.name &&
          other.isLocked == this.isLocked &&
          other.allowDuplicates == this.allowDuplicates &&
          other.albumStraightThrough == this.albumStraightThrough &&
          other.autoplayEnabled == this.autoplayEnabled &&
          other.transitionRule == this.transitionRule);
}

class PlaybackQueuesCompanion extends UpdateCompanion<PlaybackQueueRow> {
  final Value<String> id;
  final Value<int> currentIndex;
  final Value<RepeatMode> repeatMode;
  final Value<QueueSource> source;
  final Value<bool> shuffleEnabled;
  final Value<int?> preShuffleCurrentIndex;
  final Value<int> positionMs;
  final Value<String?> name;
  final Value<bool> isLocked;
  final Value<bool> allowDuplicates;
  final Value<bool> albumStraightThrough;
  final Value<bool> autoplayEnabled;
  final Value<QueueTransitionRule> transitionRule;
  final Value<int> rowid;
  const PlaybackQueuesCompanion({
    this.id = const Value.absent(),
    this.currentIndex = const Value.absent(),
    this.repeatMode = const Value.absent(),
    this.source = const Value.absent(),
    this.shuffleEnabled = const Value.absent(),
    this.preShuffleCurrentIndex = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.name = const Value.absent(),
    this.isLocked = const Value.absent(),
    this.allowDuplicates = const Value.absent(),
    this.albumStraightThrough = const Value.absent(),
    this.autoplayEnabled = const Value.absent(),
    this.transitionRule = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaybackQueuesCompanion.insert({
    required String id,
    required int currentIndex,
    required RepeatMode repeatMode,
    required QueueSource source,
    this.shuffleEnabled = const Value.absent(),
    this.preShuffleCurrentIndex = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.name = const Value.absent(),
    this.isLocked = const Value.absent(),
    this.allowDuplicates = const Value.absent(),
    this.albumStraightThrough = const Value.absent(),
    this.autoplayEnabled = const Value.absent(),
    this.transitionRule = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        currentIndex = Value(currentIndex),
        repeatMode = Value(repeatMode),
        source = Value(source);
  static Insertable<PlaybackQueueRow> custom({
    Expression<String>? id,
    Expression<int>? currentIndex,
    Expression<String>? repeatMode,
    Expression<String>? source,
    Expression<bool>? shuffleEnabled,
    Expression<int>? preShuffleCurrentIndex,
    Expression<int>? positionMs,
    Expression<String>? name,
    Expression<bool>? isLocked,
    Expression<bool>? allowDuplicates,
    Expression<bool>? albumStraightThrough,
    Expression<bool>? autoplayEnabled,
    Expression<String>? transitionRule,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (currentIndex != null) 'current_index': currentIndex,
      if (repeatMode != null) 'repeat_mode': repeatMode,
      if (source != null) 'source': source,
      if (shuffleEnabled != null) 'shuffle_enabled': shuffleEnabled,
      if (preShuffleCurrentIndex != null)
        'pre_shuffle_current_index': preShuffleCurrentIndex,
      if (positionMs != null) 'position_ms': positionMs,
      if (name != null) 'name': name,
      if (isLocked != null) 'is_locked': isLocked,
      if (allowDuplicates != null) 'allow_duplicates': allowDuplicates,
      if (albumStraightThrough != null)
        'album_straight_through': albumStraightThrough,
      if (autoplayEnabled != null) 'autoplay_enabled': autoplayEnabled,
      if (transitionRule != null) 'transition_rule': transitionRule,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaybackQueuesCompanion copyWith(
      {Value<String>? id,
      Value<int>? currentIndex,
      Value<RepeatMode>? repeatMode,
      Value<QueueSource>? source,
      Value<bool>? shuffleEnabled,
      Value<int?>? preShuffleCurrentIndex,
      Value<int>? positionMs,
      Value<String?>? name,
      Value<bool>? isLocked,
      Value<bool>? allowDuplicates,
      Value<bool>? albumStraightThrough,
      Value<bool>? autoplayEnabled,
      Value<QueueTransitionRule>? transitionRule,
      Value<int>? rowid}) {
    return PlaybackQueuesCompanion(
      id: id ?? this.id,
      currentIndex: currentIndex ?? this.currentIndex,
      repeatMode: repeatMode ?? this.repeatMode,
      source: source ?? this.source,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      preShuffleCurrentIndex:
          preShuffleCurrentIndex ?? this.preShuffleCurrentIndex,
      positionMs: positionMs ?? this.positionMs,
      name: name ?? this.name,
      isLocked: isLocked ?? this.isLocked,
      allowDuplicates: allowDuplicates ?? this.allowDuplicates,
      albumStraightThrough: albumStraightThrough ?? this.albumStraightThrough,
      autoplayEnabled: autoplayEnabled ?? this.autoplayEnabled,
      transitionRule: transitionRule ?? this.transitionRule,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (currentIndex.present) {
      map['current_index'] = Variable<int>(currentIndex.value);
    }
    if (repeatMode.present) {
      map['repeat_mode'] = Variable<String>(
          $PlaybackQueuesTable.$converterrepeatMode.toSql(repeatMode.value));
    }
    if (source.present) {
      map['source'] = Variable<String>(
          $PlaybackQueuesTable.$convertersource.toSql(source.value));
    }
    if (shuffleEnabled.present) {
      map['shuffle_enabled'] = Variable<bool>(shuffleEnabled.value);
    }
    if (preShuffleCurrentIndex.present) {
      map['pre_shuffle_current_index'] =
          Variable<int>(preShuffleCurrentIndex.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isLocked.present) {
      map['is_locked'] = Variable<bool>(isLocked.value);
    }
    if (allowDuplicates.present) {
      map['allow_duplicates'] = Variable<bool>(allowDuplicates.value);
    }
    if (albumStraightThrough.present) {
      map['album_straight_through'] =
          Variable<bool>(albumStraightThrough.value);
    }
    if (autoplayEnabled.present) {
      map['autoplay_enabled'] = Variable<bool>(autoplayEnabled.value);
    }
    if (transitionRule.present) {
      map['transition_rule'] = Variable<String>($PlaybackQueuesTable
          .$convertertransitionRule
          .toSql(transitionRule.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackQueuesCompanion(')
          ..write('id: $id, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('repeatMode: $repeatMode, ')
          ..write('source: $source, ')
          ..write('shuffleEnabled: $shuffleEnabled, ')
          ..write('preShuffleCurrentIndex: $preShuffleCurrentIndex, ')
          ..write('positionMs: $positionMs, ')
          ..write('name: $name, ')
          ..write('isLocked: $isLocked, ')
          ..write('allowDuplicates: $allowDuplicates, ')
          ..write('albumStraightThrough: $albumStraightThrough, ')
          ..write('autoplayEnabled: $autoplayEnabled, ')
          ..write('transitionRule: $transitionRule, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QueueSongsTable extends QueueSongs
    with TableInfo<$QueueSongsTable, QueueSongRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QueueSongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _queueIdMeta =
      const VerificationMeta('queueId');
  @override
  late final GeneratedColumn<String> queueId = GeneratedColumn<String>(
      'queue_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES playback_queues (id)'));
  static const VerificationMeta _listKindMeta =
      const VerificationMeta('listKind');
  @override
  late final GeneratedColumn<String> listKind = GeneratedColumn<String>(
      'list_kind', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
      'song_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES songs (id)'));
  @override
  List<GeneratedColumn> get $columns => [queueId, listKind, position, songId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'queue_songs';
  @override
  VerificationContext validateIntegrity(Insertable<QueueSongRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('queue_id')) {
      context.handle(_queueIdMeta,
          queueId.isAcceptableOrUnknown(data['queue_id']!, _queueIdMeta));
    } else if (isInserting) {
      context.missing(_queueIdMeta);
    }
    if (data.containsKey('list_kind')) {
      context.handle(_listKindMeta,
          listKind.isAcceptableOrUnknown(data['list_kind']!, _listKindMeta));
    } else if (isInserting) {
      context.missing(_listKindMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(_songIdMeta,
          songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta));
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {queueId, listKind, position};
  @override
  QueueSongRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QueueSongRow(
      queueId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}queue_id'])!,
      listKind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}list_kind'])!,
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      songId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}song_id'])!,
    );
  }

  @override
  $QueueSongsTable createAlias(String alias) {
    return $QueueSongsTable(attachedDatabase, alias);
  }
}

class QueueSongRow extends DataClass implements Insertable<QueueSongRow> {
  final String queueId;

  /// 'current' or 'preShuffle'. Plain String, not a converted enum: this is
  /// Data-layer-only plumbing with no Domain-side equivalent type, so a
  /// converter would be ceremony around two literals.
  final String listKind;
  final int position;

  /// References the stable integer id of [Songs]. See the column comment
  /// in `songs_table.dart` on why this id is a plain INTEGER PRIMARY KEY
  /// and never recycled.
  final int songId;
  const QueueSongRow(
      {required this.queueId,
      required this.listKind,
      required this.position,
      required this.songId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['queue_id'] = Variable<String>(queueId);
    map['list_kind'] = Variable<String>(listKind);
    map['position'] = Variable<int>(position);
    map['song_id'] = Variable<int>(songId);
    return map;
  }

  QueueSongsCompanion toCompanion(bool nullToAbsent) {
    return QueueSongsCompanion(
      queueId: Value(queueId),
      listKind: Value(listKind),
      position: Value(position),
      songId: Value(songId),
    );
  }

  factory QueueSongRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QueueSongRow(
      queueId: serializer.fromJson<String>(json['queueId']),
      listKind: serializer.fromJson<String>(json['listKind']),
      position: serializer.fromJson<int>(json['position']),
      songId: serializer.fromJson<int>(json['songId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'queueId': serializer.toJson<String>(queueId),
      'listKind': serializer.toJson<String>(listKind),
      'position': serializer.toJson<int>(position),
      'songId': serializer.toJson<int>(songId),
    };
  }

  QueueSongRow copyWith(
          {String? queueId, String? listKind, int? position, int? songId}) =>
      QueueSongRow(
        queueId: queueId ?? this.queueId,
        listKind: listKind ?? this.listKind,
        position: position ?? this.position,
        songId: songId ?? this.songId,
      );
  QueueSongRow copyWithCompanion(QueueSongsCompanion data) {
    return QueueSongRow(
      queueId: data.queueId.present ? data.queueId.value : this.queueId,
      listKind: data.listKind.present ? data.listKind.value : this.listKind,
      position: data.position.present ? data.position.value : this.position,
      songId: data.songId.present ? data.songId.value : this.songId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QueueSongRow(')
          ..write('queueId: $queueId, ')
          ..write('listKind: $listKind, ')
          ..write('position: $position, ')
          ..write('songId: $songId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(queueId, listKind, position, songId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QueueSongRow &&
          other.queueId == this.queueId &&
          other.listKind == this.listKind &&
          other.position == this.position &&
          other.songId == this.songId);
}

class QueueSongsCompanion extends UpdateCompanion<QueueSongRow> {
  final Value<String> queueId;
  final Value<String> listKind;
  final Value<int> position;
  final Value<int> songId;
  final Value<int> rowid;
  const QueueSongsCompanion({
    this.queueId = const Value.absent(),
    this.listKind = const Value.absent(),
    this.position = const Value.absent(),
    this.songId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QueueSongsCompanion.insert({
    required String queueId,
    required String listKind,
    required int position,
    required int songId,
    this.rowid = const Value.absent(),
  })  : queueId = Value(queueId),
        listKind = Value(listKind),
        position = Value(position),
        songId = Value(songId);
  static Insertable<QueueSongRow> custom({
    Expression<String>? queueId,
    Expression<String>? listKind,
    Expression<int>? position,
    Expression<int>? songId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (queueId != null) 'queue_id': queueId,
      if (listKind != null) 'list_kind': listKind,
      if (position != null) 'position': position,
      if (songId != null) 'song_id': songId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QueueSongsCompanion copyWith(
      {Value<String>? queueId,
      Value<String>? listKind,
      Value<int>? position,
      Value<int>? songId,
      Value<int>? rowid}) {
    return QueueSongsCompanion(
      queueId: queueId ?? this.queueId,
      listKind: listKind ?? this.listKind,
      position: position ?? this.position,
      songId: songId ?? this.songId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (queueId.present) {
      map['queue_id'] = Variable<String>(queueId.value);
    }
    if (listKind.present) {
      map['list_kind'] = Variable<String>(listKind.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QueueSongsCompanion(')
          ..write('queueId: $queueId, ')
          ..write('listKind: $listKind, ')
          ..write('position: $position, ')
          ..write('songId: $songId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaybackSettingsTableTable extends PlaybackSettingsTable
    with TableInfo<$PlaybackSettingsTableTable, PlaybackSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  late final GeneratedColumnWithTypeConverter<CrossfadeMode, String>
      crossfadeMode = GeneratedColumn<String>(
              'crossfade_mode', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<CrossfadeMode>(
              $PlaybackSettingsTableTable.$convertercrossfadeMode);
  static const VerificationMeta _crossfadeDurationMsMeta =
      const VerificationMeta('crossfadeDurationMs');
  @override
  late final GeneratedColumn<int> crossfadeDurationMs = GeneratedColumn<int>(
      'crossfade_duration_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _isAutoDurationMeta =
      const VerificationMeta('isAutoDuration');
  @override
  late final GeneratedColumn<bool> isAutoDuration = GeneratedColumn<bool>(
      'is_auto_duration', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_auto_duration" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _speedHundredthsMeta =
      const VerificationMeta('speedHundredths');
  @override
  late final GeneratedColumn<int> speedHundredths = GeneratedColumn<int>(
      'speed_hundredths', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _pitchCorrectionEnabledMeta =
      const VerificationMeta('pitchCorrectionEnabled');
  @override
  late final GeneratedColumn<bool> pitchCorrectionEnabled =
      GeneratedColumn<bool>('pitch_correction_enabled', aliasedName, false,
          type: DriftSqlType.bool,
          requiredDuringInsert: true,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'CHECK ("pitch_correction_enabled" IN (0, 1))'));
  @override
  late final GeneratedColumnWithTypeConverter<ReplayGainMode, String>
      replayGainMode = GeneratedColumn<String>(
              'replay_gain_mode', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('track'))
          .withConverter<ReplayGainMode>(
              $PlaybackSettingsTableTable.$converterreplayGainMode);
  static const VerificationMeta _replayGainPreAmpDbMeta =
      const VerificationMeta('replayGainPreAmpDb');
  @override
  late final GeneratedColumn<double> replayGainPreAmpDb =
      GeneratedColumn<double>('replay_gain_pre_amp_db', aliasedName, false,
          type: DriftSqlType.double,
          requiredDuringInsert: false,
          defaultValue: const Constant(0.0));
  static const VerificationMeta _replayGainPreventClippingMeta =
      const VerificationMeta('replayGainPreventClipping');
  @override
  late final GeneratedColumn<bool> replayGainPreventClipping =
      GeneratedColumn<bool>('replay_gain_prevent_clipping', aliasedName, false,
          type: DriftSqlType.bool,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'CHECK ("replay_gain_prevent_clipping" IN (0, 1))'),
          defaultValue: const Constant(true));
  static const VerificationMeta _volumeMeta = const VerificationMeta('volume');
  @override
  late final GeneratedColumn<double> volume = GeneratedColumn<double>(
      'volume', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(1.0));
  static const VerificationMeta _fineVolumeControlMeta =
      const VerificationMeta('fineVolumeControl');
  @override
  late final GeneratedColumn<bool> fineVolumeControl = GeneratedColumn<bool>(
      'fine_volume_control', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("fine_volume_control" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _loudVolumeWarningPercentMeta =
      const VerificationMeta('loudVolumeWarningPercent');
  @override
  late final GeneratedColumn<int> loudVolumeWarningPercent =
      GeneratedColumn<int>('loud_volume_warning_percent', aliasedName, false,
          type: DriftSqlType.int,
          requiredDuringInsert: false,
          defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        crossfadeMode,
        crossfadeDurationMs,
        isAutoDuration,
        speedHundredths,
        pitchCorrectionEnabled,
        replayGainMode,
        replayGainPreAmpDb,
        replayGainPreventClipping,
        volume,
        fineVolumeControl,
        loudVolumeWarningPercent
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_settings_table';
  @override
  VerificationContext validateIntegrity(
      Insertable<PlaybackSettingsRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('crossfade_duration_ms')) {
      context.handle(
          _crossfadeDurationMsMeta,
          crossfadeDurationMs.isAcceptableOrUnknown(
              data['crossfade_duration_ms']!, _crossfadeDurationMsMeta));
    } else if (isInserting) {
      context.missing(_crossfadeDurationMsMeta);
    }
    if (data.containsKey('is_auto_duration')) {
      context.handle(
          _isAutoDurationMeta,
          isAutoDuration.isAcceptableOrUnknown(
              data['is_auto_duration']!, _isAutoDurationMeta));
    }
    if (data.containsKey('speed_hundredths')) {
      context.handle(
          _speedHundredthsMeta,
          speedHundredths.isAcceptableOrUnknown(
              data['speed_hundredths']!, _speedHundredthsMeta));
    } else if (isInserting) {
      context.missing(_speedHundredthsMeta);
    }
    if (data.containsKey('pitch_correction_enabled')) {
      context.handle(
          _pitchCorrectionEnabledMeta,
          pitchCorrectionEnabled.isAcceptableOrUnknown(
              data['pitch_correction_enabled']!, _pitchCorrectionEnabledMeta));
    } else if (isInserting) {
      context.missing(_pitchCorrectionEnabledMeta);
    }
    if (data.containsKey('replay_gain_pre_amp_db')) {
      context.handle(
          _replayGainPreAmpDbMeta,
          replayGainPreAmpDb.isAcceptableOrUnknown(
              data['replay_gain_pre_amp_db']!, _replayGainPreAmpDbMeta));
    }
    if (data.containsKey('replay_gain_prevent_clipping')) {
      context.handle(
          _replayGainPreventClippingMeta,
          replayGainPreventClipping.isAcceptableOrUnknown(
              data['replay_gain_prevent_clipping']!,
              _replayGainPreventClippingMeta));
    }
    if (data.containsKey('volume')) {
      context.handle(_volumeMeta,
          volume.isAcceptableOrUnknown(data['volume']!, _volumeMeta));
    }
    if (data.containsKey('fine_volume_control')) {
      context.handle(
          _fineVolumeControlMeta,
          fineVolumeControl.isAcceptableOrUnknown(
              data['fine_volume_control']!, _fineVolumeControlMeta));
    }
    if (data.containsKey('loud_volume_warning_percent')) {
      context.handle(
          _loudVolumeWarningPercentMeta,
          loudVolumeWarningPercent.isAcceptableOrUnknown(
              data['loud_volume_warning_percent']!,
              _loudVolumeWarningPercentMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaybackSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaybackSettingsRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      crossfadeMode: $PlaybackSettingsTableTable.$convertercrossfadeMode
          .fromSql(attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}crossfade_mode'])!),
      crossfadeDurationMs: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}crossfade_duration_ms'])!,
      isAutoDuration: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_auto_duration'])!,
      speedHundredths: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}speed_hundredths'])!,
      pitchCorrectionEnabled: attachedDatabase.typeMapping.read(
          DriftSqlType.bool,
          data['${effectivePrefix}pitch_correction_enabled'])!,
      replayGainMode: $PlaybackSettingsTableTable.$converterreplayGainMode
          .fromSql(attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}replay_gain_mode'])!),
      replayGainPreAmpDb: attachedDatabase.typeMapping.read(DriftSqlType.double,
          data['${effectivePrefix}replay_gain_pre_amp_db'])!,
      replayGainPreventClipping: attachedDatabase.typeMapping.read(
          DriftSqlType.bool,
          data['${effectivePrefix}replay_gain_prevent_clipping'])!,
      volume: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}volume'])!,
      fineVolumeControl: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}fine_volume_control'])!,
      loudVolumeWarningPercent: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}loud_volume_warning_percent'])!,
    );
  }

  @override
  $PlaybackSettingsTableTable createAlias(String alias) {
    return $PlaybackSettingsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<CrossfadeMode, String> $convertercrossfadeMode =
      const CrossfadeModeConverter();
  static TypeConverter<ReplayGainMode, String> $converterreplayGainMode =
      const ReplayGainModeConverter();
}

class PlaybackSettingsRow extends DataClass
    implements Insertable<PlaybackSettingsRow> {
  final int id;
  final CrossfadeMode crossfadeMode;
  final int crossfadeDurationMs;

  /// Stores whether the user selected Auto or Manual duration.
  final bool isAutoDuration;
  final int speedHundredths;
  final bool pitchCorrectionEnabled;

  /// Schema-26 ReplayGain & volume options.
  final ReplayGainMode replayGainMode;
  final double replayGainPreAmpDb;
  final bool replayGainPreventClipping;
  final double volume;
  final bool fineVolumeControl;
  final int loudVolumeWarningPercent;
  const PlaybackSettingsRow(
      {required this.id,
      required this.crossfadeMode,
      required this.crossfadeDurationMs,
      required this.isAutoDuration,
      required this.speedHundredths,
      required this.pitchCorrectionEnabled,
      required this.replayGainMode,
      required this.replayGainPreAmpDb,
      required this.replayGainPreventClipping,
      required this.volume,
      required this.fineVolumeControl,
      required this.loudVolumeWarningPercent});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['crossfade_mode'] = Variable<String>($PlaybackSettingsTableTable
          .$convertercrossfadeMode
          .toSql(crossfadeMode));
    }
    map['crossfade_duration_ms'] = Variable<int>(crossfadeDurationMs);
    map['is_auto_duration'] = Variable<bool>(isAutoDuration);
    map['speed_hundredths'] = Variable<int>(speedHundredths);
    map['pitch_correction_enabled'] = Variable<bool>(pitchCorrectionEnabled);
    {
      map['replay_gain_mode'] = Variable<String>($PlaybackSettingsTableTable
          .$converterreplayGainMode
          .toSql(replayGainMode));
    }
    map['replay_gain_pre_amp_db'] = Variable<double>(replayGainPreAmpDb);
    map['replay_gain_prevent_clipping'] =
        Variable<bool>(replayGainPreventClipping);
    map['volume'] = Variable<double>(volume);
    map['fine_volume_control'] = Variable<bool>(fineVolumeControl);
    map['loud_volume_warning_percent'] =
        Variable<int>(loudVolumeWarningPercent);
    return map;
  }

  PlaybackSettingsTableCompanion toCompanion(bool nullToAbsent) {
    return PlaybackSettingsTableCompanion(
      id: Value(id),
      crossfadeMode: Value(crossfadeMode),
      crossfadeDurationMs: Value(crossfadeDurationMs),
      isAutoDuration: Value(isAutoDuration),
      speedHundredths: Value(speedHundredths),
      pitchCorrectionEnabled: Value(pitchCorrectionEnabled),
      replayGainMode: Value(replayGainMode),
      replayGainPreAmpDb: Value(replayGainPreAmpDb),
      replayGainPreventClipping: Value(replayGainPreventClipping),
      volume: Value(volume),
      fineVolumeControl: Value(fineVolumeControl),
      loudVolumeWarningPercent: Value(loudVolumeWarningPercent),
    );
  }

  factory PlaybackSettingsRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaybackSettingsRow(
      id: serializer.fromJson<int>(json['id']),
      crossfadeMode: serializer.fromJson<CrossfadeMode>(json['crossfadeMode']),
      crossfadeDurationMs:
          serializer.fromJson<int>(json['crossfadeDurationMs']),
      isAutoDuration: serializer.fromJson<bool>(json['isAutoDuration']),
      speedHundredths: serializer.fromJson<int>(json['speedHundredths']),
      pitchCorrectionEnabled:
          serializer.fromJson<bool>(json['pitchCorrectionEnabled']),
      replayGainMode:
          serializer.fromJson<ReplayGainMode>(json['replayGainMode']),
      replayGainPreAmpDb:
          serializer.fromJson<double>(json['replayGainPreAmpDb']),
      replayGainPreventClipping:
          serializer.fromJson<bool>(json['replayGainPreventClipping']),
      volume: serializer.fromJson<double>(json['volume']),
      fineVolumeControl: serializer.fromJson<bool>(json['fineVolumeControl']),
      loudVolumeWarningPercent:
          serializer.fromJson<int>(json['loudVolumeWarningPercent']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'crossfadeMode': serializer.toJson<CrossfadeMode>(crossfadeMode),
      'crossfadeDurationMs': serializer.toJson<int>(crossfadeDurationMs),
      'isAutoDuration': serializer.toJson<bool>(isAutoDuration),
      'speedHundredths': serializer.toJson<int>(speedHundredths),
      'pitchCorrectionEnabled': serializer.toJson<bool>(pitchCorrectionEnabled),
      'replayGainMode': serializer.toJson<ReplayGainMode>(replayGainMode),
      'replayGainPreAmpDb': serializer.toJson<double>(replayGainPreAmpDb),
      'replayGainPreventClipping':
          serializer.toJson<bool>(replayGainPreventClipping),
      'volume': serializer.toJson<double>(volume),
      'fineVolumeControl': serializer.toJson<bool>(fineVolumeControl),
      'loudVolumeWarningPercent':
          serializer.toJson<int>(loudVolumeWarningPercent),
    };
  }

  PlaybackSettingsRow copyWith(
          {int? id,
          CrossfadeMode? crossfadeMode,
          int? crossfadeDurationMs,
          bool? isAutoDuration,
          int? speedHundredths,
          bool? pitchCorrectionEnabled,
          ReplayGainMode? replayGainMode,
          double? replayGainPreAmpDb,
          bool? replayGainPreventClipping,
          double? volume,
          bool? fineVolumeControl,
          int? loudVolumeWarningPercent}) =>
      PlaybackSettingsRow(
        id: id ?? this.id,
        crossfadeMode: crossfadeMode ?? this.crossfadeMode,
        crossfadeDurationMs: crossfadeDurationMs ?? this.crossfadeDurationMs,
        isAutoDuration: isAutoDuration ?? this.isAutoDuration,
        speedHundredths: speedHundredths ?? this.speedHundredths,
        pitchCorrectionEnabled:
            pitchCorrectionEnabled ?? this.pitchCorrectionEnabled,
        replayGainMode: replayGainMode ?? this.replayGainMode,
        replayGainPreAmpDb: replayGainPreAmpDb ?? this.replayGainPreAmpDb,
        replayGainPreventClipping:
            replayGainPreventClipping ?? this.replayGainPreventClipping,
        volume: volume ?? this.volume,
        fineVolumeControl: fineVolumeControl ?? this.fineVolumeControl,
        loudVolumeWarningPercent:
            loudVolumeWarningPercent ?? this.loudVolumeWarningPercent,
      );
  PlaybackSettingsRow copyWithCompanion(PlaybackSettingsTableCompanion data) {
    return PlaybackSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      crossfadeMode: data.crossfadeMode.present
          ? data.crossfadeMode.value
          : this.crossfadeMode,
      crossfadeDurationMs: data.crossfadeDurationMs.present
          ? data.crossfadeDurationMs.value
          : this.crossfadeDurationMs,
      isAutoDuration: data.isAutoDuration.present
          ? data.isAutoDuration.value
          : this.isAutoDuration,
      speedHundredths: data.speedHundredths.present
          ? data.speedHundredths.value
          : this.speedHundredths,
      pitchCorrectionEnabled: data.pitchCorrectionEnabled.present
          ? data.pitchCorrectionEnabled.value
          : this.pitchCorrectionEnabled,
      replayGainMode: data.replayGainMode.present
          ? data.replayGainMode.value
          : this.replayGainMode,
      replayGainPreAmpDb: data.replayGainPreAmpDb.present
          ? data.replayGainPreAmpDb.value
          : this.replayGainPreAmpDb,
      replayGainPreventClipping: data.replayGainPreventClipping.present
          ? data.replayGainPreventClipping.value
          : this.replayGainPreventClipping,
      volume: data.volume.present ? data.volume.value : this.volume,
      fineVolumeControl: data.fineVolumeControl.present
          ? data.fineVolumeControl.value
          : this.fineVolumeControl,
      loudVolumeWarningPercent: data.loudVolumeWarningPercent.present
          ? data.loudVolumeWarningPercent.value
          : this.loudVolumeWarningPercent,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackSettingsRow(')
          ..write('id: $id, ')
          ..write('crossfadeMode: $crossfadeMode, ')
          ..write('crossfadeDurationMs: $crossfadeDurationMs, ')
          ..write('isAutoDuration: $isAutoDuration, ')
          ..write('speedHundredths: $speedHundredths, ')
          ..write('pitchCorrectionEnabled: $pitchCorrectionEnabled, ')
          ..write('replayGainMode: $replayGainMode, ')
          ..write('replayGainPreAmpDb: $replayGainPreAmpDb, ')
          ..write('replayGainPreventClipping: $replayGainPreventClipping, ')
          ..write('volume: $volume, ')
          ..write('fineVolumeControl: $fineVolumeControl, ')
          ..write('loudVolumeWarningPercent: $loudVolumeWarningPercent')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      crossfadeMode,
      crossfadeDurationMs,
      isAutoDuration,
      speedHundredths,
      pitchCorrectionEnabled,
      replayGainMode,
      replayGainPreAmpDb,
      replayGainPreventClipping,
      volume,
      fineVolumeControl,
      loudVolumeWarningPercent);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackSettingsRow &&
          other.id == this.id &&
          other.crossfadeMode == this.crossfadeMode &&
          other.crossfadeDurationMs == this.crossfadeDurationMs &&
          other.isAutoDuration == this.isAutoDuration &&
          other.speedHundredths == this.speedHundredths &&
          other.pitchCorrectionEnabled == this.pitchCorrectionEnabled &&
          other.replayGainMode == this.replayGainMode &&
          other.replayGainPreAmpDb == this.replayGainPreAmpDb &&
          other.replayGainPreventClipping == this.replayGainPreventClipping &&
          other.volume == this.volume &&
          other.fineVolumeControl == this.fineVolumeControl &&
          other.loudVolumeWarningPercent == this.loudVolumeWarningPercent);
}

class PlaybackSettingsTableCompanion
    extends UpdateCompanion<PlaybackSettingsRow> {
  final Value<int> id;
  final Value<CrossfadeMode> crossfadeMode;
  final Value<int> crossfadeDurationMs;
  final Value<bool> isAutoDuration;
  final Value<int> speedHundredths;
  final Value<bool> pitchCorrectionEnabled;
  final Value<ReplayGainMode> replayGainMode;
  final Value<double> replayGainPreAmpDb;
  final Value<bool> replayGainPreventClipping;
  final Value<double> volume;
  final Value<bool> fineVolumeControl;
  final Value<int> loudVolumeWarningPercent;
  const PlaybackSettingsTableCompanion({
    this.id = const Value.absent(),
    this.crossfadeMode = const Value.absent(),
    this.crossfadeDurationMs = const Value.absent(),
    this.isAutoDuration = const Value.absent(),
    this.speedHundredths = const Value.absent(),
    this.pitchCorrectionEnabled = const Value.absent(),
    this.replayGainMode = const Value.absent(),
    this.replayGainPreAmpDb = const Value.absent(),
    this.replayGainPreventClipping = const Value.absent(),
    this.volume = const Value.absent(),
    this.fineVolumeControl = const Value.absent(),
    this.loudVolumeWarningPercent = const Value.absent(),
  });
  PlaybackSettingsTableCompanion.insert({
    this.id = const Value.absent(),
    required CrossfadeMode crossfadeMode,
    required int crossfadeDurationMs,
    this.isAutoDuration = const Value.absent(),
    required int speedHundredths,
    required bool pitchCorrectionEnabled,
    this.replayGainMode = const Value.absent(),
    this.replayGainPreAmpDb = const Value.absent(),
    this.replayGainPreventClipping = const Value.absent(),
    this.volume = const Value.absent(),
    this.fineVolumeControl = const Value.absent(),
    this.loudVolumeWarningPercent = const Value.absent(),
  })  : crossfadeMode = Value(crossfadeMode),
        crossfadeDurationMs = Value(crossfadeDurationMs),
        speedHundredths = Value(speedHundredths),
        pitchCorrectionEnabled = Value(pitchCorrectionEnabled);
  static Insertable<PlaybackSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? crossfadeMode,
    Expression<int>? crossfadeDurationMs,
    Expression<bool>? isAutoDuration,
    Expression<int>? speedHundredths,
    Expression<bool>? pitchCorrectionEnabled,
    Expression<String>? replayGainMode,
    Expression<double>? replayGainPreAmpDb,
    Expression<bool>? replayGainPreventClipping,
    Expression<double>? volume,
    Expression<bool>? fineVolumeControl,
    Expression<int>? loudVolumeWarningPercent,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (crossfadeMode != null) 'crossfade_mode': crossfadeMode,
      if (crossfadeDurationMs != null)
        'crossfade_duration_ms': crossfadeDurationMs,
      if (isAutoDuration != null) 'is_auto_duration': isAutoDuration,
      if (speedHundredths != null) 'speed_hundredths': speedHundredths,
      if (pitchCorrectionEnabled != null)
        'pitch_correction_enabled': pitchCorrectionEnabled,
      if (replayGainMode != null) 'replay_gain_mode': replayGainMode,
      if (replayGainPreAmpDb != null)
        'replay_gain_pre_amp_db': replayGainPreAmpDb,
      if (replayGainPreventClipping != null)
        'replay_gain_prevent_clipping': replayGainPreventClipping,
      if (volume != null) 'volume': volume,
      if (fineVolumeControl != null) 'fine_volume_control': fineVolumeControl,
      if (loudVolumeWarningPercent != null)
        'loud_volume_warning_percent': loudVolumeWarningPercent,
    });
  }

  PlaybackSettingsTableCompanion copyWith(
      {Value<int>? id,
      Value<CrossfadeMode>? crossfadeMode,
      Value<int>? crossfadeDurationMs,
      Value<bool>? isAutoDuration,
      Value<int>? speedHundredths,
      Value<bool>? pitchCorrectionEnabled,
      Value<ReplayGainMode>? replayGainMode,
      Value<double>? replayGainPreAmpDb,
      Value<bool>? replayGainPreventClipping,
      Value<double>? volume,
      Value<bool>? fineVolumeControl,
      Value<int>? loudVolumeWarningPercent}) {
    return PlaybackSettingsTableCompanion(
      id: id ?? this.id,
      crossfadeMode: crossfadeMode ?? this.crossfadeMode,
      crossfadeDurationMs: crossfadeDurationMs ?? this.crossfadeDurationMs,
      isAutoDuration: isAutoDuration ?? this.isAutoDuration,
      speedHundredths: speedHundredths ?? this.speedHundredths,
      pitchCorrectionEnabled:
          pitchCorrectionEnabled ?? this.pitchCorrectionEnabled,
      replayGainMode: replayGainMode ?? this.replayGainMode,
      replayGainPreAmpDb: replayGainPreAmpDb ?? this.replayGainPreAmpDb,
      replayGainPreventClipping:
          replayGainPreventClipping ?? this.replayGainPreventClipping,
      volume: volume ?? this.volume,
      fineVolumeControl: fineVolumeControl ?? this.fineVolumeControl,
      loudVolumeWarningPercent:
          loudVolumeWarningPercent ?? this.loudVolumeWarningPercent,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (crossfadeMode.present) {
      map['crossfade_mode'] = Variable<String>($PlaybackSettingsTableTable
          .$convertercrossfadeMode
          .toSql(crossfadeMode.value));
    }
    if (crossfadeDurationMs.present) {
      map['crossfade_duration_ms'] = Variable<int>(crossfadeDurationMs.value);
    }
    if (isAutoDuration.present) {
      map['is_auto_duration'] = Variable<bool>(isAutoDuration.value);
    }
    if (speedHundredths.present) {
      map['speed_hundredths'] = Variable<int>(speedHundredths.value);
    }
    if (pitchCorrectionEnabled.present) {
      map['pitch_correction_enabled'] =
          Variable<bool>(pitchCorrectionEnabled.value);
    }
    if (replayGainMode.present) {
      map['replay_gain_mode'] = Variable<String>($PlaybackSettingsTableTable
          .$converterreplayGainMode
          .toSql(replayGainMode.value));
    }
    if (replayGainPreAmpDb.present) {
      map['replay_gain_pre_amp_db'] =
          Variable<double>(replayGainPreAmpDb.value);
    }
    if (replayGainPreventClipping.present) {
      map['replay_gain_prevent_clipping'] =
          Variable<bool>(replayGainPreventClipping.value);
    }
    if (volume.present) {
      map['volume'] = Variable<double>(volume.value);
    }
    if (fineVolumeControl.present) {
      map['fine_volume_control'] = Variable<bool>(fineVolumeControl.value);
    }
    if (loudVolumeWarningPercent.present) {
      map['loud_volume_warning_percent'] =
          Variable<int>(loudVolumeWarningPercent.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackSettingsTableCompanion(')
          ..write('id: $id, ')
          ..write('crossfadeMode: $crossfadeMode, ')
          ..write('crossfadeDurationMs: $crossfadeDurationMs, ')
          ..write('isAutoDuration: $isAutoDuration, ')
          ..write('speedHundredths: $speedHundredths, ')
          ..write('pitchCorrectionEnabled: $pitchCorrectionEnabled, ')
          ..write('replayGainMode: $replayGainMode, ')
          ..write('replayGainPreAmpDb: $replayGainPreAmpDb, ')
          ..write('replayGainPreventClipping: $replayGainPreventClipping, ')
          ..write('volume: $volume, ')
          ..write('fineVolumeControl: $fineVolumeControl, ')
          ..write('loudVolumeWarningPercent: $loudVolumeWarningPercent')
          ..write(')'))
        .toString();
  }
}

class $ActiveSessionTableTable extends ActiveSessionTable
    with TableInfo<$ActiveSessionTableTable, ActiveSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActiveSessionTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _activeQueueIdMeta =
      const VerificationMeta('activeQueueId');
  @override
  late final GeneratedColumn<String> activeQueueId = GeneratedColumn<String>(
      'active_queue_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _positionMsMeta =
      const VerificationMeta('positionMs');
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
      'position_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [id, activeQueueId, positionMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'active_session_table';
  @override
  VerificationContext validateIntegrity(Insertable<ActiveSessionRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('active_queue_id')) {
      context.handle(
          _activeQueueIdMeta,
          activeQueueId.isAcceptableOrUnknown(
              data['active_queue_id']!, _activeQueueIdMeta));
    } else if (isInserting) {
      context.missing(_activeQueueIdMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
          _positionMsMeta,
          positionMs.isAcceptableOrUnknown(
              data['position_ms']!, _positionMsMeta));
    } else if (isInserting) {
      context.missing(_positionMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActiveSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActiveSessionRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      activeQueueId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}active_queue_id'])!,
      positionMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position_ms'])!,
    );
  }

  @override
  $ActiveSessionTableTable createAlias(String alias) {
    return $ActiveSessionTableTable(attachedDatabase, alias);
  }
}

class ActiveSessionRow extends DataClass
    implements Insertable<ActiveSessionRow> {
  final int id;
  final String activeQueueId;
  final int positionMs;
  const ActiveSessionRow(
      {required this.id,
      required this.activeQueueId,
      required this.positionMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['active_queue_id'] = Variable<String>(activeQueueId);
    map['position_ms'] = Variable<int>(positionMs);
    return map;
  }

  ActiveSessionTableCompanion toCompanion(bool nullToAbsent) {
    return ActiveSessionTableCompanion(
      id: Value(id),
      activeQueueId: Value(activeQueueId),
      positionMs: Value(positionMs),
    );
  }

  factory ActiveSessionRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActiveSessionRow(
      id: serializer.fromJson<int>(json['id']),
      activeQueueId: serializer.fromJson<String>(json['activeQueueId']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'activeQueueId': serializer.toJson<String>(activeQueueId),
      'positionMs': serializer.toJson<int>(positionMs),
    };
  }

  ActiveSessionRow copyWith(
          {int? id, String? activeQueueId, int? positionMs}) =>
      ActiveSessionRow(
        id: id ?? this.id,
        activeQueueId: activeQueueId ?? this.activeQueueId,
        positionMs: positionMs ?? this.positionMs,
      );
  ActiveSessionRow copyWithCompanion(ActiveSessionTableCompanion data) {
    return ActiveSessionRow(
      id: data.id.present ? data.id.value : this.id,
      activeQueueId: data.activeQueueId.present
          ? data.activeQueueId.value
          : this.activeQueueId,
      positionMs:
          data.positionMs.present ? data.positionMs.value : this.positionMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActiveSessionRow(')
          ..write('id: $id, ')
          ..write('activeQueueId: $activeQueueId, ')
          ..write('positionMs: $positionMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, activeQueueId, positionMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActiveSessionRow &&
          other.id == this.id &&
          other.activeQueueId == this.activeQueueId &&
          other.positionMs == this.positionMs);
}

class ActiveSessionTableCompanion extends UpdateCompanion<ActiveSessionRow> {
  final Value<int> id;
  final Value<String> activeQueueId;
  final Value<int> positionMs;
  const ActiveSessionTableCompanion({
    this.id = const Value.absent(),
    this.activeQueueId = const Value.absent(),
    this.positionMs = const Value.absent(),
  });
  ActiveSessionTableCompanion.insert({
    this.id = const Value.absent(),
    required String activeQueueId,
    required int positionMs,
  })  : activeQueueId = Value(activeQueueId),
        positionMs = Value(positionMs);
  static Insertable<ActiveSessionRow> custom({
    Expression<int>? id,
    Expression<String>? activeQueueId,
    Expression<int>? positionMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (activeQueueId != null) 'active_queue_id': activeQueueId,
      if (positionMs != null) 'position_ms': positionMs,
    });
  }

  ActiveSessionTableCompanion copyWith(
      {Value<int>? id, Value<String>? activeQueueId, Value<int>? positionMs}) {
    return ActiveSessionTableCompanion(
      id: id ?? this.id,
      activeQueueId: activeQueueId ?? this.activeQueueId,
      positionMs: positionMs ?? this.positionMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (activeQueueId.present) {
      map['active_queue_id'] = Variable<String>(activeQueueId.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActiveSessionTableCompanion(')
          ..write('id: $id, ')
          ..write('activeQueueId: $activeQueueId, ')
          ..write('positionMs: $positionMs')
          ..write(')'))
        .toString();
  }
}

class $PlaylistsTable extends Playlists
    with TableInfo<$PlaylistsTable, PlaylistRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dateCreatedUtcMsMeta =
      const VerificationMeta('dateCreatedUtcMs');
  @override
  late final GeneratedColumn<int> dateCreatedUtcMs = GeneratedColumn<int>(
      'date_created_utc_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [id, name, dateCreatedUtcMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlists';
  @override
  VerificationContext validateIntegrity(Insertable<PlaylistRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('date_created_utc_ms')) {
      context.handle(
          _dateCreatedUtcMsMeta,
          dateCreatedUtcMs.isAcceptableOrUnknown(
              data['date_created_utc_ms']!, _dateCreatedUtcMsMeta));
    } else if (isInserting) {
      context.missing(_dateCreatedUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaylistRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      dateCreatedUtcMs: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}date_created_utc_ms'])!,
    );
  }

  @override
  $PlaylistsTable createAlias(String alias) {
    return $PlaylistsTable(attachedDatabase, alias);
  }
}

class PlaylistRow extends DataClass implements Insertable<PlaylistRow> {
  final String id;
  final String name;
  final int dateCreatedUtcMs;
  const PlaylistRow(
      {required this.id, required this.name, required this.dateCreatedUtcMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['date_created_utc_ms'] = Variable<int>(dateCreatedUtcMs);
    return map;
  }

  PlaylistsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistsCompanion(
      id: Value(id),
      name: Value(name),
      dateCreatedUtcMs: Value(dateCreatedUtcMs),
    );
  }

  factory PlaylistRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      dateCreatedUtcMs: serializer.fromJson<int>(json['dateCreatedUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'dateCreatedUtcMs': serializer.toJson<int>(dateCreatedUtcMs),
    };
  }

  PlaylistRow copyWith({String? id, String? name, int? dateCreatedUtcMs}) =>
      PlaylistRow(
        id: id ?? this.id,
        name: name ?? this.name,
        dateCreatedUtcMs: dateCreatedUtcMs ?? this.dateCreatedUtcMs,
      );
  PlaylistRow copyWithCompanion(PlaylistsCompanion data) {
    return PlaylistRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      dateCreatedUtcMs: data.dateCreatedUtcMs.present
          ? data.dateCreatedUtcMs.value
          : this.dateCreatedUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('dateCreatedUtcMs: $dateCreatedUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, dateCreatedUtcMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.dateCreatedUtcMs == this.dateCreatedUtcMs);
}

class PlaylistsCompanion extends UpdateCompanion<PlaylistRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> dateCreatedUtcMs;
  final Value<int> rowid;
  const PlaylistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.dateCreatedUtcMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaylistsCompanion.insert({
    required String id,
    required String name,
    required int dateCreatedUtcMs,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        dateCreatedUtcMs = Value(dateCreatedUtcMs);
  static Insertable<PlaylistRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? dateCreatedUtcMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (dateCreatedUtcMs != null) 'date_created_utc_ms': dateCreatedUtcMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaylistsCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<int>? dateCreatedUtcMs,
      Value<int>? rowid}) {
    return PlaylistsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      dateCreatedUtcMs: dateCreatedUtcMs ?? this.dateCreatedUtcMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (dateCreatedUtcMs.present) {
      map['date_created_utc_ms'] = Variable<int>(dateCreatedUtcMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('dateCreatedUtcMs: $dateCreatedUtcMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaylistSongsTable extends PlaylistSongs
    with TableInfo<$PlaylistSongsTable, PlaylistSongRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistSongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _playlistIdMeta =
      const VerificationMeta('playlistId');
  @override
  late final GeneratedColumn<String> playlistId = GeneratedColumn<String>(
      'playlist_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES playlists (id)'));
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
      'song_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES songs (id)'));
  @override
  List<GeneratedColumn> get $columns => [playlistId, position, songId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlist_songs';
  @override
  VerificationContext validateIntegrity(Insertable<PlaylistSongRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('playlist_id')) {
      context.handle(
          _playlistIdMeta,
          playlistId.isAcceptableOrUnknown(
              data['playlist_id']!, _playlistIdMeta));
    } else if (isInserting) {
      context.missing(_playlistIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(_songIdMeta,
          songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta));
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {playlistId, position};
  @override
  PlaylistSongRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistSongRow(
      playlistId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}playlist_id'])!,
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      songId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}song_id'])!,
    );
  }

  @override
  $PlaylistSongsTable createAlias(String alias) {
    return $PlaylistSongsTable(attachedDatabase, alias);
  }
}

class PlaylistSongRow extends DataClass implements Insertable<PlaylistSongRow> {
  final String playlistId;
  final int position;

  /// References the stable integer id of [Songs]. See the column comment
  /// in `songs_table.dart` on why this id is a plain INTEGER PRIMARY KEY
  /// and never recycled.
  final int songId;
  const PlaylistSongRow(
      {required this.playlistId, required this.position, required this.songId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['playlist_id'] = Variable<String>(playlistId);
    map['position'] = Variable<int>(position);
    map['song_id'] = Variable<int>(songId);
    return map;
  }

  PlaylistSongsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistSongsCompanion(
      playlistId: Value(playlistId),
      position: Value(position),
      songId: Value(songId),
    );
  }

  factory PlaylistSongRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistSongRow(
      playlistId: serializer.fromJson<String>(json['playlistId']),
      position: serializer.fromJson<int>(json['position']),
      songId: serializer.fromJson<int>(json['songId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'playlistId': serializer.toJson<String>(playlistId),
      'position': serializer.toJson<int>(position),
      'songId': serializer.toJson<int>(songId),
    };
  }

  PlaylistSongRow copyWith({String? playlistId, int? position, int? songId}) =>
      PlaylistSongRow(
        playlistId: playlistId ?? this.playlistId,
        position: position ?? this.position,
        songId: songId ?? this.songId,
      );
  PlaylistSongRow copyWithCompanion(PlaylistSongsCompanion data) {
    return PlaylistSongRow(
      playlistId:
          data.playlistId.present ? data.playlistId.value : this.playlistId,
      position: data.position.present ? data.position.value : this.position,
      songId: data.songId.present ? data.songId.value : this.songId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistSongRow(')
          ..write('playlistId: $playlistId, ')
          ..write('position: $position, ')
          ..write('songId: $songId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(playlistId, position, songId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistSongRow &&
          other.playlistId == this.playlistId &&
          other.position == this.position &&
          other.songId == this.songId);
}

class PlaylistSongsCompanion extends UpdateCompanion<PlaylistSongRow> {
  final Value<String> playlistId;
  final Value<int> position;
  final Value<int> songId;
  final Value<int> rowid;
  const PlaylistSongsCompanion({
    this.playlistId = const Value.absent(),
    this.position = const Value.absent(),
    this.songId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaylistSongsCompanion.insert({
    required String playlistId,
    required int position,
    required int songId,
    this.rowid = const Value.absent(),
  })  : playlistId = Value(playlistId),
        position = Value(position),
        songId = Value(songId);
  static Insertable<PlaylistSongRow> custom({
    Expression<String>? playlistId,
    Expression<int>? position,
    Expression<int>? songId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (playlistId != null) 'playlist_id': playlistId,
      if (position != null) 'position': position,
      if (songId != null) 'song_id': songId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaylistSongsCompanion copyWith(
      {Value<String>? playlistId,
      Value<int>? position,
      Value<int>? songId,
      Value<int>? rowid}) {
    return PlaylistSongsCompanion(
      playlistId: playlistId ?? this.playlistId,
      position: position ?? this.position,
      songId: songId ?? this.songId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (playlistId.present) {
      map['playlist_id'] = Variable<String>(playlistId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistSongsCompanion(')
          ..write('playlistId: $playlistId, ')
          ..write('position: $position, ')
          ..write('songId: $songId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaybackHistoryTable extends PlaybackHistory
    with TableInfo<$PlaybackHistoryTable, PlaybackHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
      'song_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES songs (id)'));
  static const VerificationMeta _timestampUtcMsMeta =
      const VerificationMeta('timestampUtcMs');
  @override
  late final GeneratedColumn<int> timestampUtcMs = GeneratedColumn<int>(
      'timestamp_utc_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [id, songId, timestampUtcMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_history';
  @override
  VerificationContext validateIntegrity(Insertable<PlaybackHistoryRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('song_id')) {
      context.handle(_songIdMeta,
          songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta));
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('timestamp_utc_ms')) {
      context.handle(
          _timestampUtcMsMeta,
          timestampUtcMs.isAcceptableOrUnknown(
              data['timestamp_utc_ms']!, _timestampUtcMsMeta));
    } else if (isInserting) {
      context.missing(_timestampUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaybackHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaybackHistoryRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      songId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}song_id'])!,
      timestampUtcMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}timestamp_utc_ms'])!,
    );
  }

  @override
  $PlaybackHistoryTable createAlias(String alias) {
    return $PlaybackHistoryTable(attachedDatabase, alias);
  }
}

class PlaybackHistoryRow extends DataClass
    implements Insertable<PlaybackHistoryRow> {
  final int id;

  /// References the stable integer id of [Songs]. See the column comment
  /// in `songs_table.dart` on why this id is a plain INTEGER PRIMARY KEY
  /// and never recycled.
  final int songId;

  /// When the song was played (Epoch milliseconds, UTC).
  final int timestampUtcMs;
  const PlaybackHistoryRow(
      {required this.id, required this.songId, required this.timestampUtcMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['song_id'] = Variable<int>(songId);
    map['timestamp_utc_ms'] = Variable<int>(timestampUtcMs);
    return map;
  }

  PlaybackHistoryCompanion toCompanion(bool nullToAbsent) {
    return PlaybackHistoryCompanion(
      id: Value(id),
      songId: Value(songId),
      timestampUtcMs: Value(timestampUtcMs),
    );
  }

  factory PlaybackHistoryRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaybackHistoryRow(
      id: serializer.fromJson<int>(json['id']),
      songId: serializer.fromJson<int>(json['songId']),
      timestampUtcMs: serializer.fromJson<int>(json['timestampUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'songId': serializer.toJson<int>(songId),
      'timestampUtcMs': serializer.toJson<int>(timestampUtcMs),
    };
  }

  PlaybackHistoryRow copyWith({int? id, int? songId, int? timestampUtcMs}) =>
      PlaybackHistoryRow(
        id: id ?? this.id,
        songId: songId ?? this.songId,
        timestampUtcMs: timestampUtcMs ?? this.timestampUtcMs,
      );
  PlaybackHistoryRow copyWithCompanion(PlaybackHistoryCompanion data) {
    return PlaybackHistoryRow(
      id: data.id.present ? data.id.value : this.id,
      songId: data.songId.present ? data.songId.value : this.songId,
      timestampUtcMs: data.timestampUtcMs.present
          ? data.timestampUtcMs.value
          : this.timestampUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackHistoryRow(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('timestampUtcMs: $timestampUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, songId, timestampUtcMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackHistoryRow &&
          other.id == this.id &&
          other.songId == this.songId &&
          other.timestampUtcMs == this.timestampUtcMs);
}

class PlaybackHistoryCompanion extends UpdateCompanion<PlaybackHistoryRow> {
  final Value<int> id;
  final Value<int> songId;
  final Value<int> timestampUtcMs;
  const PlaybackHistoryCompanion({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    this.timestampUtcMs = const Value.absent(),
  });
  PlaybackHistoryCompanion.insert({
    this.id = const Value.absent(),
    required int songId,
    required int timestampUtcMs,
  })  : songId = Value(songId),
        timestampUtcMs = Value(timestampUtcMs);
  static Insertable<PlaybackHistoryRow> custom({
    Expression<int>? id,
    Expression<int>? songId,
    Expression<int>? timestampUtcMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songId != null) 'song_id': songId,
      if (timestampUtcMs != null) 'timestamp_utc_ms': timestampUtcMs,
    });
  }

  PlaybackHistoryCompanion copyWith(
      {Value<int>? id, Value<int>? songId, Value<int>? timestampUtcMs}) {
    return PlaybackHistoryCompanion(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      timestampUtcMs: timestampUtcMs ?? this.timestampUtcMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (timestampUtcMs.present) {
      map['timestamp_utc_ms'] = Variable<int>(timestampUtcMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackHistoryCompanion(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('timestampUtcMs: $timestampUtcMs')
          ..write(')'))
        .toString();
  }
}

class $ItemInteractionsTable extends ItemInteractions
    with TableInfo<$ItemInteractionsTable, ItemInteractionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItemInteractionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
      'item_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _itemTypeMeta =
      const VerificationMeta('itemType');
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
      'item_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _interactionMeta =
      const VerificationMeta('interaction');
  @override
  late final GeneratedColumn<int> interaction = GeneratedColumn<int>(
      'interaction', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _timestampUtcMsMeta =
      const VerificationMeta('timestampUtcMs');
  @override
  late final GeneratedColumn<int> timestampUtcMs = GeneratedColumn<int>(
      'timestamp_utc_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [itemId, itemType, interaction, timestampUtcMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item_interactions';
  @override
  VerificationContext validateIntegrity(Insertable<ItemInteractionRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('item_type')) {
      context.handle(_itemTypeMeta,
          itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta));
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('interaction')) {
      context.handle(
          _interactionMeta,
          interaction.isAcceptableOrUnknown(
              data['interaction']!, _interactionMeta));
    } else if (isInserting) {
      context.missing(_interactionMeta);
    }
    if (data.containsKey('timestamp_utc_ms')) {
      context.handle(
          _timestampUtcMsMeta,
          timestampUtcMs.isAcceptableOrUnknown(
              data['timestamp_utc_ms']!, _timestampUtcMsMeta));
    } else if (isInserting) {
      context.missing(_timestampUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, itemType};
  @override
  ItemInteractionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemInteractionRow(
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_id'])!,
      itemType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_type'])!,
      interaction: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}interaction'])!,
      timestampUtcMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}timestamp_utc_ms'])!,
    );
  }

  @override
  $ItemInteractionsTable createAlias(String alias) {
    return $ItemInteractionsTable(attachedDatabase, alias);
  }
}

class ItemInteractionRow extends DataClass
    implements Insertable<ItemInteractionRow> {
  /// The SongId, PlaylistId, Album name, or Artist name.
  final String itemId;

  /// 'song', 'album', 'artist', or 'playlist'.
  final String itemType;

  /// 1 for Like (Heart), -1 for Dislike (Heart-break).
  /// If a user removes their like, the row is deleted entirely.
  final int interaction;
  final int timestampUtcMs;
  const ItemInteractionRow(
      {required this.itemId,
      required this.itemType,
      required this.interaction,
      required this.timestampUtcMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['item_type'] = Variable<String>(itemType);
    map['interaction'] = Variable<int>(interaction);
    map['timestamp_utc_ms'] = Variable<int>(timestampUtcMs);
    return map;
  }

  ItemInteractionsCompanion toCompanion(bool nullToAbsent) {
    return ItemInteractionsCompanion(
      itemId: Value(itemId),
      itemType: Value(itemType),
      interaction: Value(interaction),
      timestampUtcMs: Value(timestampUtcMs),
    );
  }

  factory ItemInteractionRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemInteractionRow(
      itemId: serializer.fromJson<String>(json['itemId']),
      itemType: serializer.fromJson<String>(json['itemType']),
      interaction: serializer.fromJson<int>(json['interaction']),
      timestampUtcMs: serializer.fromJson<int>(json['timestampUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemId': serializer.toJson<String>(itemId),
      'itemType': serializer.toJson<String>(itemType),
      'interaction': serializer.toJson<int>(interaction),
      'timestampUtcMs': serializer.toJson<int>(timestampUtcMs),
    };
  }

  ItemInteractionRow copyWith(
          {String? itemId,
          String? itemType,
          int? interaction,
          int? timestampUtcMs}) =>
      ItemInteractionRow(
        itemId: itemId ?? this.itemId,
        itemType: itemType ?? this.itemType,
        interaction: interaction ?? this.interaction,
        timestampUtcMs: timestampUtcMs ?? this.timestampUtcMs,
      );
  ItemInteractionRow copyWithCompanion(ItemInteractionsCompanion data) {
    return ItemInteractionRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      interaction:
          data.interaction.present ? data.interaction.value : this.interaction,
      timestampUtcMs: data.timestampUtcMs.present
          ? data.timestampUtcMs.value
          : this.timestampUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemInteractionRow(')
          ..write('itemId: $itemId, ')
          ..write('itemType: $itemType, ')
          ..write('interaction: $interaction, ')
          ..write('timestampUtcMs: $timestampUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(itemId, itemType, interaction, timestampUtcMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemInteractionRow &&
          other.itemId == this.itemId &&
          other.itemType == this.itemType &&
          other.interaction == this.interaction &&
          other.timestampUtcMs == this.timestampUtcMs);
}

class ItemInteractionsCompanion extends UpdateCompanion<ItemInteractionRow> {
  final Value<String> itemId;
  final Value<String> itemType;
  final Value<int> interaction;
  final Value<int> timestampUtcMs;
  final Value<int> rowid;
  const ItemInteractionsCompanion({
    this.itemId = const Value.absent(),
    this.itemType = const Value.absent(),
    this.interaction = const Value.absent(),
    this.timestampUtcMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ItemInteractionsCompanion.insert({
    required String itemId,
    required String itemType,
    required int interaction,
    required int timestampUtcMs,
    this.rowid = const Value.absent(),
  })  : itemId = Value(itemId),
        itemType = Value(itemType),
        interaction = Value(interaction),
        timestampUtcMs = Value(timestampUtcMs);
  static Insertable<ItemInteractionRow> custom({
    Expression<String>? itemId,
    Expression<String>? itemType,
    Expression<int>? interaction,
    Expression<int>? timestampUtcMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (itemType != null) 'item_type': itemType,
      if (interaction != null) 'interaction': interaction,
      if (timestampUtcMs != null) 'timestamp_utc_ms': timestampUtcMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ItemInteractionsCompanion copyWith(
      {Value<String>? itemId,
      Value<String>? itemType,
      Value<int>? interaction,
      Value<int>? timestampUtcMs,
      Value<int>? rowid}) {
    return ItemInteractionsCompanion(
      itemId: itemId ?? this.itemId,
      itemType: itemType ?? this.itemType,
      interaction: interaction ?? this.interaction,
      timestampUtcMs: timestampUtcMs ?? this.timestampUtcMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (interaction.present) {
      map['interaction'] = Variable<int>(interaction.value);
    }
    if (timestampUtcMs.present) {
      map['timestamp_utc_ms'] = Variable<int>(timestampUtcMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemInteractionsCompanion(')
          ..write('itemId: $itemId, ')
          ..write('itemType: $itemType, ')
          ..write('interaction: $interaction, ')
          ..write('timestampUtcMs: $timestampUtcMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppPreferencesTableTable extends AppPreferencesTable
    with TableInfo<$AppPreferencesTableTable, AppPreferencesRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppPreferencesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isOnboardingCompletedMeta =
      const VerificationMeta('isOnboardingCompleted');
  @override
  late final GeneratedColumn<bool> isOnboardingCompleted =
      GeneratedColumn<bool>('is_onboarding_completed', aliasedName, false,
          type: DriftSqlType.bool,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'CHECK ("is_onboarding_completed" IN (0, 1))'),
          defaultValue: const Constant(false));
  @override
  late final GeneratedColumnWithTypeConverter<PerformanceProfile, String>
      performanceProfile = GeneratedColumn<String>(
              'performance_profile', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<PerformanceProfile>(
              $AppPreferencesTableTable.$converterperformanceProfile);
  @override
  late final GeneratedColumnWithTypeConverter<AppThemeMode, String> themeMode =
      GeneratedColumn<String>('theme_mode', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<AppThemeMode>(
              $AppPreferencesTableTable.$converterthemeMode);
  @override
  late final GeneratedColumnWithTypeConverter<LyricsAlignment, String>
      lyricsAlignment = GeneratedColumn<String>(
              'lyrics_alignment', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('center'))
          .withConverter<LyricsAlignment>(
              $AppPreferencesTableTable.$converterlyricsAlignment);
  @override
  late final GeneratedColumnWithTypeConverter<LyricsFontSize, String>
      lyricsFontSize = GeneratedColumn<String>(
              'lyrics_font_size', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('medium'))
          .withConverter<LyricsFontSize>(
              $AppPreferencesTableTable.$converterlyricsFontSize);
  static const VerificationMeta _lyricsBlurEnabledMeta =
      const VerificationMeta('lyricsBlurEnabled');
  @override
  late final GeneratedColumn<bool> lyricsBlurEnabled = GeneratedColumn<bool>(
      'lyrics_blur_enabled', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("lyrics_blur_enabled" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _lyricsHighlightWordsMeta =
      const VerificationMeta('lyricsHighlightWords');
  @override
  late final GeneratedColumn<bool> lyricsHighlightWords = GeneratedColumn<bool>(
      'lyrics_highlight_words', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("lyrics_highlight_words" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _useSystemFontMeta =
      const VerificationMeta('useSystemFont');
  @override
  late final GeneratedColumn<bool> useSystemFont = GeneratedColumn<bool>(
      'use_system_font', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("use_system_font" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  late final GeneratedColumnWithTypeConverter<PlayLogThreshold, String>
      playLogThreshold = GeneratedColumn<String>(
              'play_log_threshold', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('quarter'))
          .withConverter<PlayLogThreshold>(
              $AppPreferencesTableTable.$converterplayLogThreshold);
  static const VerificationMeta _playLogThresholdPercentMeta =
      const VerificationMeta('playLogThresholdPercent');
  @override
  late final GeneratedColumn<int> playLogThresholdPercent =
      GeneratedColumn<int>('play_log_threshold_percent', aliasedName, false,
          type: DriftSqlType.int,
          requiredDuringInsert: false,
          defaultValue: const Constant(25));
  static const VerificationMeta _playLogMaxCapMinutesMeta =
      const VerificationMeta('playLogMaxCapMinutes');
  @override
  late final GeneratedColumn<int> playLogMaxCapMinutes = GeneratedColumn<int>(
      'play_log_max_cap_minutes', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(4));
  static const VerificationMeta _playLogMaxCapSecondsMeta =
      const VerificationMeta('playLogMaxCapSeconds');
  @override
  late final GeneratedColumn<int> playLogMaxCapSeconds = GeneratedColumn<int>(
      'play_log_max_cap_seconds', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(60));
  static const VerificationMeta _notificationShowLikeMeta =
      const VerificationMeta('notificationShowLike');
  @override
  late final GeneratedColumn<bool> notificationShowLike = GeneratedColumn<bool>(
      'notification_show_like', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("notification_show_like" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _notificationShowDislikeMeta =
      const VerificationMeta('notificationShowDislike');
  @override
  late final GeneratedColumn<bool> notificationShowDislike =
      GeneratedColumn<bool>('notification_show_dislike', aliasedName, false,
          type: DriftSqlType.bool,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'CHECK ("notification_show_dislike" IN (0, 1))'),
          defaultValue: const Constant(false));
  static const VerificationMeta _notificationShowShuffleMeta =
      const VerificationMeta('notificationShowShuffle');
  @override
  late final GeneratedColumn<bool> notificationShowShuffle =
      GeneratedColumn<bool>('notification_show_shuffle', aliasedName, false,
          type: DriftSqlType.bool,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'CHECK ("notification_show_shuffle" IN (0, 1))'),
          defaultValue: const Constant(false));
  static const VerificationMeta _notificationShowRepeatMeta =
      const VerificationMeta('notificationShowRepeat');
  @override
  late final GeneratedColumn<bool> notificationShowRepeat =
      GeneratedColumn<bool>('notification_show_repeat', aliasedName, false,
          type: DriftSqlType.bool,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'CHECK ("notification_show_repeat" IN (0, 1))'),
          defaultValue: const Constant(true));
  static const VerificationMeta _notificationShowCloseMeta =
      const VerificationMeta('notificationShowClose');
  @override
  late final GeneratedColumn<bool> notificationShowClose =
      GeneratedColumn<bool>('notification_show_close', aliasedName, false,
          type: DriftSqlType.bool,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'CHECK ("notification_show_close" IN (0, 1))'),
          defaultValue: const Constant(false));
  @override
  late final GeneratedColumnWithTypeConverter<NotificationAction, String>
      notificationLeftAction = GeneratedColumn<String>(
              'notification_left_action', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('like'))
          .withConverter<NotificationAction>(
              $AppPreferencesTableTable.$converternotificationLeftAction);
  @override
  late final GeneratedColumnWithTypeConverter<NotificationAction, String>
      notificationRightAction = GeneratedColumn<String>(
              'notification_right_action', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('repeat'))
          .withConverter<NotificationAction>(
              $AppPreferencesTableTable.$converternotificationRightAction);
  static const VerificationMeta _stopOnTaskRemovedMeta =
      const VerificationMeta('stopOnTaskRemoved');
  @override
  late final GeneratedColumn<bool> stopOnTaskRemoved = GeneratedColumn<bool>(
      'stop_on_task_removed', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("stop_on_task_removed" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _minimizeToTrayOnCloseMeta =
      const VerificationMeta('minimizeToTrayOnClose');
  @override
  late final GeneratedColumn<bool> minimizeToTrayOnClose =
      GeneratedColumn<bool>('minimize_to_tray_on_close', aliasedName, false,
          type: DriftSqlType.bool,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'CHECK ("minimize_to_tray_on_close" IN (0, 1))'),
          defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        isOnboardingCompleted,
        performanceProfile,
        themeMode,
        lyricsAlignment,
        lyricsFontSize,
        lyricsBlurEnabled,
        lyricsHighlightWords,
        useSystemFont,
        playLogThreshold,
        playLogThresholdPercent,
        playLogMaxCapMinutes,
        playLogMaxCapSeconds,
        notificationShowLike,
        notificationShowDislike,
        notificationShowShuffle,
        notificationShowRepeat,
        notificationShowClose,
        notificationLeftAction,
        notificationRightAction,
        stopOnTaskRemoved,
        minimizeToTrayOnClose
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_preferences_table';
  @override
  VerificationContext validateIntegrity(Insertable<AppPreferencesRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('is_onboarding_completed')) {
      context.handle(
          _isOnboardingCompletedMeta,
          isOnboardingCompleted.isAcceptableOrUnknown(
              data['is_onboarding_completed']!, _isOnboardingCompletedMeta));
    }
    if (data.containsKey('lyrics_blur_enabled')) {
      context.handle(
          _lyricsBlurEnabledMeta,
          lyricsBlurEnabled.isAcceptableOrUnknown(
              data['lyrics_blur_enabled']!, _lyricsBlurEnabledMeta));
    }
    if (data.containsKey('lyrics_highlight_words')) {
      context.handle(
          _lyricsHighlightWordsMeta,
          lyricsHighlightWords.isAcceptableOrUnknown(
              data['lyrics_highlight_words']!, _lyricsHighlightWordsMeta));
    }
    if (data.containsKey('use_system_font')) {
      context.handle(
          _useSystemFontMeta,
          useSystemFont.isAcceptableOrUnknown(
              data['use_system_font']!, _useSystemFontMeta));
    }
    if (data.containsKey('play_log_threshold_percent')) {
      context.handle(
          _playLogThresholdPercentMeta,
          playLogThresholdPercent.isAcceptableOrUnknown(
              data['play_log_threshold_percent']!,
              _playLogThresholdPercentMeta));
    }
    if (data.containsKey('play_log_max_cap_minutes')) {
      context.handle(
          _playLogMaxCapMinutesMeta,
          playLogMaxCapMinutes.isAcceptableOrUnknown(
              data['play_log_max_cap_minutes']!, _playLogMaxCapMinutesMeta));
    }
    if (data.containsKey('play_log_max_cap_seconds')) {
      context.handle(
          _playLogMaxCapSecondsMeta,
          playLogMaxCapSeconds.isAcceptableOrUnknown(
              data['play_log_max_cap_seconds']!, _playLogMaxCapSecondsMeta));
    }
    if (data.containsKey('notification_show_like')) {
      context.handle(
          _notificationShowLikeMeta,
          notificationShowLike.isAcceptableOrUnknown(
              data['notification_show_like']!, _notificationShowLikeMeta));
    }
    if (data.containsKey('notification_show_dislike')) {
      context.handle(
          _notificationShowDislikeMeta,
          notificationShowDislike.isAcceptableOrUnknown(
              data['notification_show_dislike']!,
              _notificationShowDislikeMeta));
    }
    if (data.containsKey('notification_show_shuffle')) {
      context.handle(
          _notificationShowShuffleMeta,
          notificationShowShuffle.isAcceptableOrUnknown(
              data['notification_show_shuffle']!,
              _notificationShowShuffleMeta));
    }
    if (data.containsKey('notification_show_repeat')) {
      context.handle(
          _notificationShowRepeatMeta,
          notificationShowRepeat.isAcceptableOrUnknown(
              data['notification_show_repeat']!, _notificationShowRepeatMeta));
    }
    if (data.containsKey('notification_show_close')) {
      context.handle(
          _notificationShowCloseMeta,
          notificationShowClose.isAcceptableOrUnknown(
              data['notification_show_close']!, _notificationShowCloseMeta));
    }
    if (data.containsKey('stop_on_task_removed')) {
      context.handle(
          _stopOnTaskRemovedMeta,
          stopOnTaskRemoved.isAcceptableOrUnknown(
              data['stop_on_task_removed']!, _stopOnTaskRemovedMeta));
    }
    if (data.containsKey('minimize_to_tray_on_close')) {
      context.handle(
          _minimizeToTrayOnCloseMeta,
          minimizeToTrayOnClose.isAcceptableOrUnknown(
              data['minimize_to_tray_on_close']!, _minimizeToTrayOnCloseMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppPreferencesRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppPreferencesRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      isOnboardingCompleted: attachedDatabase.typeMapping.read(
          DriftSqlType.bool,
          data['${effectivePrefix}is_onboarding_completed'])!,
      performanceProfile: $AppPreferencesTableTable.$converterperformanceProfile
          .fromSql(attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}performance_profile'])!),
      themeMode: $AppPreferencesTableTable.$converterthemeMode.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}theme_mode'])!),
      lyricsAlignment: $AppPreferencesTableTable.$converterlyricsAlignment
          .fromSql(attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}lyrics_alignment'])!),
      lyricsFontSize: $AppPreferencesTableTable.$converterlyricsFontSize
          .fromSql(attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}lyrics_font_size'])!),
      lyricsBlurEnabled: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}lyrics_blur_enabled'])!,
      lyricsHighlightWords: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}lyrics_highlight_words'])!,
      useSystemFont: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}use_system_font'])!,
      playLogThreshold: $AppPreferencesTableTable.$converterplayLogThreshold
          .fromSql(attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}play_log_threshold'])!),
      playLogThresholdPercent: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}play_log_threshold_percent'])!,
      playLogMaxCapMinutes: attachedDatabase.typeMapping.read(DriftSqlType.int,
          data['${effectivePrefix}play_log_max_cap_minutes'])!,
      playLogMaxCapSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int,
          data['${effectivePrefix}play_log_max_cap_seconds'])!,
      notificationShowLike: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}notification_show_like'])!,
      notificationShowDislike: attachedDatabase.typeMapping.read(
          DriftSqlType.bool,
          data['${effectivePrefix}notification_show_dislike'])!,
      notificationShowShuffle: attachedDatabase.typeMapping.read(
          DriftSqlType.bool,
          data['${effectivePrefix}notification_show_shuffle'])!,
      notificationShowRepeat: attachedDatabase.typeMapping.read(
          DriftSqlType.bool,
          data['${effectivePrefix}notification_show_repeat'])!,
      notificationShowClose: attachedDatabase.typeMapping.read(
          DriftSqlType.bool,
          data['${effectivePrefix}notification_show_close'])!,
      notificationLeftAction: $AppPreferencesTableTable
          .$converternotificationLeftAction
          .fromSql(attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}notification_left_action'])!),
      notificationRightAction: $AppPreferencesTableTable
          .$converternotificationRightAction
          .fromSql(attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}notification_right_action'])!),
      stopOnTaskRemoved: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}stop_on_task_removed'])!,
      minimizeToTrayOnClose: attachedDatabase.typeMapping.read(
          DriftSqlType.bool,
          data['${effectivePrefix}minimize_to_tray_on_close'])!,
    );
  }

  @override
  $AppPreferencesTableTable createAlias(String alias) {
    return $AppPreferencesTableTable(attachedDatabase, alias);
  }

  static TypeConverter<PerformanceProfile, String>
      $converterperformanceProfile = const PerformanceProfileConverter();
  static TypeConverter<AppThemeMode, String> $converterthemeMode =
      const AppThemeModeConverter();
  static TypeConverter<LyricsAlignment, String> $converterlyricsAlignment =
      const LyricsAlignmentConverter();
  static TypeConverter<LyricsFontSize, String> $converterlyricsFontSize =
      const LyricsFontSizeConverter();
  static TypeConverter<PlayLogThreshold, String> $converterplayLogThreshold =
      const PlayLogThresholdConverter();
  static TypeConverter<NotificationAction, String>
      $converternotificationLeftAction = const NotificationActionConverter();
  static TypeConverter<NotificationAction, String>
      $converternotificationRightAction = const NotificationActionConverter();
}

class AppPreferencesRow extends DataClass
    implements Insertable<AppPreferencesRow> {
  final int id;
  final bool isOnboardingCompleted;
  final PerformanceProfile performanceProfile;
  final AppThemeMode themeMode;
  final LyricsAlignment lyricsAlignment;
  final LyricsFontSize lyricsFontSize;
  final bool lyricsBlurEnabled;
  final bool lyricsHighlightWords;
  final bool useSystemFont;

  /// Legacy schema-19 column kept for backwards-safe migration.
  final PlayLogThreshold playLogThreshold;

  /// Percentage (1..100) of track duration to log a play (`100` = completion).
  final int playLogThresholdPercent;

  /// Legacy schema-20 column kept for backwards-safe migration.
  final int playLogMaxCapMinutes;

  /// Max seconds cap (0..300 in 15s steps) for long tracks (`0` = no cap).
  final int playLogMaxCapSeconds;

  /// Legacy schema-23 boolean columns kept for backwards-safe migration.
  final bool notificationShowLike;
  final bool notificationShowDislike;
  final bool notificationShowShuffle;
  final bool notificationShowRepeat;
  final bool notificationShowClose;

  /// Schema-24 explicit outer notification action slots (Android 13+ 5-slot cap).
  final NotificationAction notificationLeftAction;
  final NotificationAction notificationRightAction;
  final bool stopOnTaskRemoved;

  /// Schema-25 desktop close-to-tray preference (default true).
  final bool minimizeToTrayOnClose;
  const AppPreferencesRow(
      {required this.id,
      required this.isOnboardingCompleted,
      required this.performanceProfile,
      required this.themeMode,
      required this.lyricsAlignment,
      required this.lyricsFontSize,
      required this.lyricsBlurEnabled,
      required this.lyricsHighlightWords,
      required this.useSystemFont,
      required this.playLogThreshold,
      required this.playLogThresholdPercent,
      required this.playLogMaxCapMinutes,
      required this.playLogMaxCapSeconds,
      required this.notificationShowLike,
      required this.notificationShowDislike,
      required this.notificationShowShuffle,
      required this.notificationShowRepeat,
      required this.notificationShowClose,
      required this.notificationLeftAction,
      required this.notificationRightAction,
      required this.stopOnTaskRemoved,
      required this.minimizeToTrayOnClose});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['is_onboarding_completed'] = Variable<bool>(isOnboardingCompleted);
    {
      map['performance_profile'] = Variable<String>($AppPreferencesTableTable
          .$converterperformanceProfile
          .toSql(performanceProfile));
    }
    {
      map['theme_mode'] = Variable<String>(
          $AppPreferencesTableTable.$converterthemeMode.toSql(themeMode));
    }
    {
      map['lyrics_alignment'] = Variable<String>($AppPreferencesTableTable
          .$converterlyricsAlignment
          .toSql(lyricsAlignment));
    }
    {
      map['lyrics_font_size'] = Variable<String>($AppPreferencesTableTable
          .$converterlyricsFontSize
          .toSql(lyricsFontSize));
    }
    map['lyrics_blur_enabled'] = Variable<bool>(lyricsBlurEnabled);
    map['lyrics_highlight_words'] = Variable<bool>(lyricsHighlightWords);
    map['use_system_font'] = Variable<bool>(useSystemFont);
    {
      map['play_log_threshold'] = Variable<String>($AppPreferencesTableTable
          .$converterplayLogThreshold
          .toSql(playLogThreshold));
    }
    map['play_log_threshold_percent'] = Variable<int>(playLogThresholdPercent);
    map['play_log_max_cap_minutes'] = Variable<int>(playLogMaxCapMinutes);
    map['play_log_max_cap_seconds'] = Variable<int>(playLogMaxCapSeconds);
    map['notification_show_like'] = Variable<bool>(notificationShowLike);
    map['notification_show_dislike'] = Variable<bool>(notificationShowDislike);
    map['notification_show_shuffle'] = Variable<bool>(notificationShowShuffle);
    map['notification_show_repeat'] = Variable<bool>(notificationShowRepeat);
    map['notification_show_close'] = Variable<bool>(notificationShowClose);
    {
      map['notification_left_action'] = Variable<String>(
          $AppPreferencesTableTable.$converternotificationLeftAction
              .toSql(notificationLeftAction));
    }
    {
      map['notification_right_action'] = Variable<String>(
          $AppPreferencesTableTable.$converternotificationRightAction
              .toSql(notificationRightAction));
    }
    map['stop_on_task_removed'] = Variable<bool>(stopOnTaskRemoved);
    map['minimize_to_tray_on_close'] = Variable<bool>(minimizeToTrayOnClose);
    return map;
  }

  AppPreferencesTableCompanion toCompanion(bool nullToAbsent) {
    return AppPreferencesTableCompanion(
      id: Value(id),
      isOnboardingCompleted: Value(isOnboardingCompleted),
      performanceProfile: Value(performanceProfile),
      themeMode: Value(themeMode),
      lyricsAlignment: Value(lyricsAlignment),
      lyricsFontSize: Value(lyricsFontSize),
      lyricsBlurEnabled: Value(lyricsBlurEnabled),
      lyricsHighlightWords: Value(lyricsHighlightWords),
      useSystemFont: Value(useSystemFont),
      playLogThreshold: Value(playLogThreshold),
      playLogThresholdPercent: Value(playLogThresholdPercent),
      playLogMaxCapMinutes: Value(playLogMaxCapMinutes),
      playLogMaxCapSeconds: Value(playLogMaxCapSeconds),
      notificationShowLike: Value(notificationShowLike),
      notificationShowDislike: Value(notificationShowDislike),
      notificationShowShuffle: Value(notificationShowShuffle),
      notificationShowRepeat: Value(notificationShowRepeat),
      notificationShowClose: Value(notificationShowClose),
      notificationLeftAction: Value(notificationLeftAction),
      notificationRightAction: Value(notificationRightAction),
      stopOnTaskRemoved: Value(stopOnTaskRemoved),
      minimizeToTrayOnClose: Value(minimizeToTrayOnClose),
    );
  }

  factory AppPreferencesRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppPreferencesRow(
      id: serializer.fromJson<int>(json['id']),
      isOnboardingCompleted:
          serializer.fromJson<bool>(json['isOnboardingCompleted']),
      performanceProfile:
          serializer.fromJson<PerformanceProfile>(json['performanceProfile']),
      themeMode: serializer.fromJson<AppThemeMode>(json['themeMode']),
      lyricsAlignment:
          serializer.fromJson<LyricsAlignment>(json['lyricsAlignment']),
      lyricsFontSize:
          serializer.fromJson<LyricsFontSize>(json['lyricsFontSize']),
      lyricsBlurEnabled: serializer.fromJson<bool>(json['lyricsBlurEnabled']),
      lyricsHighlightWords:
          serializer.fromJson<bool>(json['lyricsHighlightWords']),
      useSystemFont: serializer.fromJson<bool>(json['useSystemFont']),
      playLogThreshold:
          serializer.fromJson<PlayLogThreshold>(json['playLogThreshold']),
      playLogThresholdPercent:
          serializer.fromJson<int>(json['playLogThresholdPercent']),
      playLogMaxCapMinutes:
          serializer.fromJson<int>(json['playLogMaxCapMinutes']),
      playLogMaxCapSeconds:
          serializer.fromJson<int>(json['playLogMaxCapSeconds']),
      notificationShowLike:
          serializer.fromJson<bool>(json['notificationShowLike']),
      notificationShowDislike:
          serializer.fromJson<bool>(json['notificationShowDislike']),
      notificationShowShuffle:
          serializer.fromJson<bool>(json['notificationShowShuffle']),
      notificationShowRepeat:
          serializer.fromJson<bool>(json['notificationShowRepeat']),
      notificationShowClose:
          serializer.fromJson<bool>(json['notificationShowClose']),
      notificationLeftAction: serializer
          .fromJson<NotificationAction>(json['notificationLeftAction']),
      notificationRightAction: serializer
          .fromJson<NotificationAction>(json['notificationRightAction']),
      stopOnTaskRemoved: serializer.fromJson<bool>(json['stopOnTaskRemoved']),
      minimizeToTrayOnClose:
          serializer.fromJson<bool>(json['minimizeToTrayOnClose']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'isOnboardingCompleted': serializer.toJson<bool>(isOnboardingCompleted),
      'performanceProfile':
          serializer.toJson<PerformanceProfile>(performanceProfile),
      'themeMode': serializer.toJson<AppThemeMode>(themeMode),
      'lyricsAlignment': serializer.toJson<LyricsAlignment>(lyricsAlignment),
      'lyricsFontSize': serializer.toJson<LyricsFontSize>(lyricsFontSize),
      'lyricsBlurEnabled': serializer.toJson<bool>(lyricsBlurEnabled),
      'lyricsHighlightWords': serializer.toJson<bool>(lyricsHighlightWords),
      'useSystemFont': serializer.toJson<bool>(useSystemFont),
      'playLogThreshold': serializer.toJson<PlayLogThreshold>(playLogThreshold),
      'playLogThresholdPercent':
          serializer.toJson<int>(playLogThresholdPercent),
      'playLogMaxCapMinutes': serializer.toJson<int>(playLogMaxCapMinutes),
      'playLogMaxCapSeconds': serializer.toJson<int>(playLogMaxCapSeconds),
      'notificationShowLike': serializer.toJson<bool>(notificationShowLike),
      'notificationShowDislike':
          serializer.toJson<bool>(notificationShowDislike),
      'notificationShowShuffle':
          serializer.toJson<bool>(notificationShowShuffle),
      'notificationShowRepeat': serializer.toJson<bool>(notificationShowRepeat),
      'notificationShowClose': serializer.toJson<bool>(notificationShowClose),
      'notificationLeftAction':
          serializer.toJson<NotificationAction>(notificationLeftAction),
      'notificationRightAction':
          serializer.toJson<NotificationAction>(notificationRightAction),
      'stopOnTaskRemoved': serializer.toJson<bool>(stopOnTaskRemoved),
      'minimizeToTrayOnClose': serializer.toJson<bool>(minimizeToTrayOnClose),
    };
  }

  AppPreferencesRow copyWith(
          {int? id,
          bool? isOnboardingCompleted,
          PerformanceProfile? performanceProfile,
          AppThemeMode? themeMode,
          LyricsAlignment? lyricsAlignment,
          LyricsFontSize? lyricsFontSize,
          bool? lyricsBlurEnabled,
          bool? lyricsHighlightWords,
          bool? useSystemFont,
          PlayLogThreshold? playLogThreshold,
          int? playLogThresholdPercent,
          int? playLogMaxCapMinutes,
          int? playLogMaxCapSeconds,
          bool? notificationShowLike,
          bool? notificationShowDislike,
          bool? notificationShowShuffle,
          bool? notificationShowRepeat,
          bool? notificationShowClose,
          NotificationAction? notificationLeftAction,
          NotificationAction? notificationRightAction,
          bool? stopOnTaskRemoved,
          bool? minimizeToTrayOnClose}) =>
      AppPreferencesRow(
        id: id ?? this.id,
        isOnboardingCompleted:
            isOnboardingCompleted ?? this.isOnboardingCompleted,
        performanceProfile: performanceProfile ?? this.performanceProfile,
        themeMode: themeMode ?? this.themeMode,
        lyricsAlignment: lyricsAlignment ?? this.lyricsAlignment,
        lyricsFontSize: lyricsFontSize ?? this.lyricsFontSize,
        lyricsBlurEnabled: lyricsBlurEnabled ?? this.lyricsBlurEnabled,
        lyricsHighlightWords: lyricsHighlightWords ?? this.lyricsHighlightWords,
        useSystemFont: useSystemFont ?? this.useSystemFont,
        playLogThreshold: playLogThreshold ?? this.playLogThreshold,
        playLogThresholdPercent:
            playLogThresholdPercent ?? this.playLogThresholdPercent,
        playLogMaxCapMinutes: playLogMaxCapMinutes ?? this.playLogMaxCapMinutes,
        playLogMaxCapSeconds: playLogMaxCapSeconds ?? this.playLogMaxCapSeconds,
        notificationShowLike: notificationShowLike ?? this.notificationShowLike,
        notificationShowDislike:
            notificationShowDislike ?? this.notificationShowDislike,
        notificationShowShuffle:
            notificationShowShuffle ?? this.notificationShowShuffle,
        notificationShowRepeat:
            notificationShowRepeat ?? this.notificationShowRepeat,
        notificationShowClose:
            notificationShowClose ?? this.notificationShowClose,
        notificationLeftAction:
            notificationLeftAction ?? this.notificationLeftAction,
        notificationRightAction:
            notificationRightAction ?? this.notificationRightAction,
        stopOnTaskRemoved: stopOnTaskRemoved ?? this.stopOnTaskRemoved,
        minimizeToTrayOnClose:
            minimizeToTrayOnClose ?? this.minimizeToTrayOnClose,
      );
  AppPreferencesRow copyWithCompanion(AppPreferencesTableCompanion data) {
    return AppPreferencesRow(
      id: data.id.present ? data.id.value : this.id,
      isOnboardingCompleted: data.isOnboardingCompleted.present
          ? data.isOnboardingCompleted.value
          : this.isOnboardingCompleted,
      performanceProfile: data.performanceProfile.present
          ? data.performanceProfile.value
          : this.performanceProfile,
      themeMode: data.themeMode.present ? data.themeMode.value : this.themeMode,
      lyricsAlignment: data.lyricsAlignment.present
          ? data.lyricsAlignment.value
          : this.lyricsAlignment,
      lyricsFontSize: data.lyricsFontSize.present
          ? data.lyricsFontSize.value
          : this.lyricsFontSize,
      lyricsBlurEnabled: data.lyricsBlurEnabled.present
          ? data.lyricsBlurEnabled.value
          : this.lyricsBlurEnabled,
      lyricsHighlightWords: data.lyricsHighlightWords.present
          ? data.lyricsHighlightWords.value
          : this.lyricsHighlightWords,
      useSystemFont: data.useSystemFont.present
          ? data.useSystemFont.value
          : this.useSystemFont,
      playLogThreshold: data.playLogThreshold.present
          ? data.playLogThreshold.value
          : this.playLogThreshold,
      playLogThresholdPercent: data.playLogThresholdPercent.present
          ? data.playLogThresholdPercent.value
          : this.playLogThresholdPercent,
      playLogMaxCapMinutes: data.playLogMaxCapMinutes.present
          ? data.playLogMaxCapMinutes.value
          : this.playLogMaxCapMinutes,
      playLogMaxCapSeconds: data.playLogMaxCapSeconds.present
          ? data.playLogMaxCapSeconds.value
          : this.playLogMaxCapSeconds,
      notificationShowLike: data.notificationShowLike.present
          ? data.notificationShowLike.value
          : this.notificationShowLike,
      notificationShowDislike: data.notificationShowDislike.present
          ? data.notificationShowDislike.value
          : this.notificationShowDislike,
      notificationShowShuffle: data.notificationShowShuffle.present
          ? data.notificationShowShuffle.value
          : this.notificationShowShuffle,
      notificationShowRepeat: data.notificationShowRepeat.present
          ? data.notificationShowRepeat.value
          : this.notificationShowRepeat,
      notificationShowClose: data.notificationShowClose.present
          ? data.notificationShowClose.value
          : this.notificationShowClose,
      notificationLeftAction: data.notificationLeftAction.present
          ? data.notificationLeftAction.value
          : this.notificationLeftAction,
      notificationRightAction: data.notificationRightAction.present
          ? data.notificationRightAction.value
          : this.notificationRightAction,
      stopOnTaskRemoved: data.stopOnTaskRemoved.present
          ? data.stopOnTaskRemoved.value
          : this.stopOnTaskRemoved,
      minimizeToTrayOnClose: data.minimizeToTrayOnClose.present
          ? data.minimizeToTrayOnClose.value
          : this.minimizeToTrayOnClose,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppPreferencesRow(')
          ..write('id: $id, ')
          ..write('isOnboardingCompleted: $isOnboardingCompleted, ')
          ..write('performanceProfile: $performanceProfile, ')
          ..write('themeMode: $themeMode, ')
          ..write('lyricsAlignment: $lyricsAlignment, ')
          ..write('lyricsFontSize: $lyricsFontSize, ')
          ..write('lyricsBlurEnabled: $lyricsBlurEnabled, ')
          ..write('lyricsHighlightWords: $lyricsHighlightWords, ')
          ..write('useSystemFont: $useSystemFont, ')
          ..write('playLogThreshold: $playLogThreshold, ')
          ..write('playLogThresholdPercent: $playLogThresholdPercent, ')
          ..write('playLogMaxCapMinutes: $playLogMaxCapMinutes, ')
          ..write('playLogMaxCapSeconds: $playLogMaxCapSeconds, ')
          ..write('notificationShowLike: $notificationShowLike, ')
          ..write('notificationShowDislike: $notificationShowDislike, ')
          ..write('notificationShowShuffle: $notificationShowShuffle, ')
          ..write('notificationShowRepeat: $notificationShowRepeat, ')
          ..write('notificationShowClose: $notificationShowClose, ')
          ..write('notificationLeftAction: $notificationLeftAction, ')
          ..write('notificationRightAction: $notificationRightAction, ')
          ..write('stopOnTaskRemoved: $stopOnTaskRemoved, ')
          ..write('minimizeToTrayOnClose: $minimizeToTrayOnClose')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        isOnboardingCompleted,
        performanceProfile,
        themeMode,
        lyricsAlignment,
        lyricsFontSize,
        lyricsBlurEnabled,
        lyricsHighlightWords,
        useSystemFont,
        playLogThreshold,
        playLogThresholdPercent,
        playLogMaxCapMinutes,
        playLogMaxCapSeconds,
        notificationShowLike,
        notificationShowDislike,
        notificationShowShuffle,
        notificationShowRepeat,
        notificationShowClose,
        notificationLeftAction,
        notificationRightAction,
        stopOnTaskRemoved,
        minimizeToTrayOnClose
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppPreferencesRow &&
          other.id == this.id &&
          other.isOnboardingCompleted == this.isOnboardingCompleted &&
          other.performanceProfile == this.performanceProfile &&
          other.themeMode == this.themeMode &&
          other.lyricsAlignment == this.lyricsAlignment &&
          other.lyricsFontSize == this.lyricsFontSize &&
          other.lyricsBlurEnabled == this.lyricsBlurEnabled &&
          other.lyricsHighlightWords == this.lyricsHighlightWords &&
          other.useSystemFont == this.useSystemFont &&
          other.playLogThreshold == this.playLogThreshold &&
          other.playLogThresholdPercent == this.playLogThresholdPercent &&
          other.playLogMaxCapMinutes == this.playLogMaxCapMinutes &&
          other.playLogMaxCapSeconds == this.playLogMaxCapSeconds &&
          other.notificationShowLike == this.notificationShowLike &&
          other.notificationShowDislike == this.notificationShowDislike &&
          other.notificationShowShuffle == this.notificationShowShuffle &&
          other.notificationShowRepeat == this.notificationShowRepeat &&
          other.notificationShowClose == this.notificationShowClose &&
          other.notificationLeftAction == this.notificationLeftAction &&
          other.notificationRightAction == this.notificationRightAction &&
          other.stopOnTaskRemoved == this.stopOnTaskRemoved &&
          other.minimizeToTrayOnClose == this.minimizeToTrayOnClose);
}

class AppPreferencesTableCompanion extends UpdateCompanion<AppPreferencesRow> {
  final Value<int> id;
  final Value<bool> isOnboardingCompleted;
  final Value<PerformanceProfile> performanceProfile;
  final Value<AppThemeMode> themeMode;
  final Value<LyricsAlignment> lyricsAlignment;
  final Value<LyricsFontSize> lyricsFontSize;
  final Value<bool> lyricsBlurEnabled;
  final Value<bool> lyricsHighlightWords;
  final Value<bool> useSystemFont;
  final Value<PlayLogThreshold> playLogThreshold;
  final Value<int> playLogThresholdPercent;
  final Value<int> playLogMaxCapMinutes;
  final Value<int> playLogMaxCapSeconds;
  final Value<bool> notificationShowLike;
  final Value<bool> notificationShowDislike;
  final Value<bool> notificationShowShuffle;
  final Value<bool> notificationShowRepeat;
  final Value<bool> notificationShowClose;
  final Value<NotificationAction> notificationLeftAction;
  final Value<NotificationAction> notificationRightAction;
  final Value<bool> stopOnTaskRemoved;
  final Value<bool> minimizeToTrayOnClose;
  const AppPreferencesTableCompanion({
    this.id = const Value.absent(),
    this.isOnboardingCompleted = const Value.absent(),
    this.performanceProfile = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.lyricsAlignment = const Value.absent(),
    this.lyricsFontSize = const Value.absent(),
    this.lyricsBlurEnabled = const Value.absent(),
    this.lyricsHighlightWords = const Value.absent(),
    this.useSystemFont = const Value.absent(),
    this.playLogThreshold = const Value.absent(),
    this.playLogThresholdPercent = const Value.absent(),
    this.playLogMaxCapMinutes = const Value.absent(),
    this.playLogMaxCapSeconds = const Value.absent(),
    this.notificationShowLike = const Value.absent(),
    this.notificationShowDislike = const Value.absent(),
    this.notificationShowShuffle = const Value.absent(),
    this.notificationShowRepeat = const Value.absent(),
    this.notificationShowClose = const Value.absent(),
    this.notificationLeftAction = const Value.absent(),
    this.notificationRightAction = const Value.absent(),
    this.stopOnTaskRemoved = const Value.absent(),
    this.minimizeToTrayOnClose = const Value.absent(),
  });
  AppPreferencesTableCompanion.insert({
    this.id = const Value.absent(),
    this.isOnboardingCompleted = const Value.absent(),
    required PerformanceProfile performanceProfile,
    required AppThemeMode themeMode,
    this.lyricsAlignment = const Value.absent(),
    this.lyricsFontSize = const Value.absent(),
    this.lyricsBlurEnabled = const Value.absent(),
    this.lyricsHighlightWords = const Value.absent(),
    this.useSystemFont = const Value.absent(),
    this.playLogThreshold = const Value.absent(),
    this.playLogThresholdPercent = const Value.absent(),
    this.playLogMaxCapMinutes = const Value.absent(),
    this.playLogMaxCapSeconds = const Value.absent(),
    this.notificationShowLike = const Value.absent(),
    this.notificationShowDislike = const Value.absent(),
    this.notificationShowShuffle = const Value.absent(),
    this.notificationShowRepeat = const Value.absent(),
    this.notificationShowClose = const Value.absent(),
    this.notificationLeftAction = const Value.absent(),
    this.notificationRightAction = const Value.absent(),
    this.stopOnTaskRemoved = const Value.absent(),
    this.minimizeToTrayOnClose = const Value.absent(),
  })  : performanceProfile = Value(performanceProfile),
        themeMode = Value(themeMode);
  static Insertable<AppPreferencesRow> custom({
    Expression<int>? id,
    Expression<bool>? isOnboardingCompleted,
    Expression<String>? performanceProfile,
    Expression<String>? themeMode,
    Expression<String>? lyricsAlignment,
    Expression<String>? lyricsFontSize,
    Expression<bool>? lyricsBlurEnabled,
    Expression<bool>? lyricsHighlightWords,
    Expression<bool>? useSystemFont,
    Expression<String>? playLogThreshold,
    Expression<int>? playLogThresholdPercent,
    Expression<int>? playLogMaxCapMinutes,
    Expression<int>? playLogMaxCapSeconds,
    Expression<bool>? notificationShowLike,
    Expression<bool>? notificationShowDislike,
    Expression<bool>? notificationShowShuffle,
    Expression<bool>? notificationShowRepeat,
    Expression<bool>? notificationShowClose,
    Expression<String>? notificationLeftAction,
    Expression<String>? notificationRightAction,
    Expression<bool>? stopOnTaskRemoved,
    Expression<bool>? minimizeToTrayOnClose,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (isOnboardingCompleted != null)
        'is_onboarding_completed': isOnboardingCompleted,
      if (performanceProfile != null) 'performance_profile': performanceProfile,
      if (themeMode != null) 'theme_mode': themeMode,
      if (lyricsAlignment != null) 'lyrics_alignment': lyricsAlignment,
      if (lyricsFontSize != null) 'lyrics_font_size': lyricsFontSize,
      if (lyricsBlurEnabled != null) 'lyrics_blur_enabled': lyricsBlurEnabled,
      if (lyricsHighlightWords != null)
        'lyrics_highlight_words': lyricsHighlightWords,
      if (useSystemFont != null) 'use_system_font': useSystemFont,
      if (playLogThreshold != null) 'play_log_threshold': playLogThreshold,
      if (playLogThresholdPercent != null)
        'play_log_threshold_percent': playLogThresholdPercent,
      if (playLogMaxCapMinutes != null)
        'play_log_max_cap_minutes': playLogMaxCapMinutes,
      if (playLogMaxCapSeconds != null)
        'play_log_max_cap_seconds': playLogMaxCapSeconds,
      if (notificationShowLike != null)
        'notification_show_like': notificationShowLike,
      if (notificationShowDislike != null)
        'notification_show_dislike': notificationShowDislike,
      if (notificationShowShuffle != null)
        'notification_show_shuffle': notificationShowShuffle,
      if (notificationShowRepeat != null)
        'notification_show_repeat': notificationShowRepeat,
      if (notificationShowClose != null)
        'notification_show_close': notificationShowClose,
      if (notificationLeftAction != null)
        'notification_left_action': notificationLeftAction,
      if (notificationRightAction != null)
        'notification_right_action': notificationRightAction,
      if (stopOnTaskRemoved != null) 'stop_on_task_removed': stopOnTaskRemoved,
      if (minimizeToTrayOnClose != null)
        'minimize_to_tray_on_close': minimizeToTrayOnClose,
    });
  }

  AppPreferencesTableCompanion copyWith(
      {Value<int>? id,
      Value<bool>? isOnboardingCompleted,
      Value<PerformanceProfile>? performanceProfile,
      Value<AppThemeMode>? themeMode,
      Value<LyricsAlignment>? lyricsAlignment,
      Value<LyricsFontSize>? lyricsFontSize,
      Value<bool>? lyricsBlurEnabled,
      Value<bool>? lyricsHighlightWords,
      Value<bool>? useSystemFont,
      Value<PlayLogThreshold>? playLogThreshold,
      Value<int>? playLogThresholdPercent,
      Value<int>? playLogMaxCapMinutes,
      Value<int>? playLogMaxCapSeconds,
      Value<bool>? notificationShowLike,
      Value<bool>? notificationShowDislike,
      Value<bool>? notificationShowShuffle,
      Value<bool>? notificationShowRepeat,
      Value<bool>? notificationShowClose,
      Value<NotificationAction>? notificationLeftAction,
      Value<NotificationAction>? notificationRightAction,
      Value<bool>? stopOnTaskRemoved,
      Value<bool>? minimizeToTrayOnClose}) {
    return AppPreferencesTableCompanion(
      id: id ?? this.id,
      isOnboardingCompleted:
          isOnboardingCompleted ?? this.isOnboardingCompleted,
      performanceProfile: performanceProfile ?? this.performanceProfile,
      themeMode: themeMode ?? this.themeMode,
      lyricsAlignment: lyricsAlignment ?? this.lyricsAlignment,
      lyricsFontSize: lyricsFontSize ?? this.lyricsFontSize,
      lyricsBlurEnabled: lyricsBlurEnabled ?? this.lyricsBlurEnabled,
      lyricsHighlightWords: lyricsHighlightWords ?? this.lyricsHighlightWords,
      useSystemFont: useSystemFont ?? this.useSystemFont,
      playLogThreshold: playLogThreshold ?? this.playLogThreshold,
      playLogThresholdPercent:
          playLogThresholdPercent ?? this.playLogThresholdPercent,
      playLogMaxCapMinutes: playLogMaxCapMinutes ?? this.playLogMaxCapMinutes,
      playLogMaxCapSeconds: playLogMaxCapSeconds ?? this.playLogMaxCapSeconds,
      notificationShowLike: notificationShowLike ?? this.notificationShowLike,
      notificationShowDislike:
          notificationShowDislike ?? this.notificationShowDislike,
      notificationShowShuffle:
          notificationShowShuffle ?? this.notificationShowShuffle,
      notificationShowRepeat:
          notificationShowRepeat ?? this.notificationShowRepeat,
      notificationShowClose:
          notificationShowClose ?? this.notificationShowClose,
      notificationLeftAction:
          notificationLeftAction ?? this.notificationLeftAction,
      notificationRightAction:
          notificationRightAction ?? this.notificationRightAction,
      stopOnTaskRemoved: stopOnTaskRemoved ?? this.stopOnTaskRemoved,
      minimizeToTrayOnClose:
          minimizeToTrayOnClose ?? this.minimizeToTrayOnClose,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (isOnboardingCompleted.present) {
      map['is_onboarding_completed'] =
          Variable<bool>(isOnboardingCompleted.value);
    }
    if (performanceProfile.present) {
      map['performance_profile'] = Variable<String>($AppPreferencesTableTable
          .$converterperformanceProfile
          .toSql(performanceProfile.value));
    }
    if (themeMode.present) {
      map['theme_mode'] = Variable<String>(
          $AppPreferencesTableTable.$converterthemeMode.toSql(themeMode.value));
    }
    if (lyricsAlignment.present) {
      map['lyrics_alignment'] = Variable<String>($AppPreferencesTableTable
          .$converterlyricsAlignment
          .toSql(lyricsAlignment.value));
    }
    if (lyricsFontSize.present) {
      map['lyrics_font_size'] = Variable<String>($AppPreferencesTableTable
          .$converterlyricsFontSize
          .toSql(lyricsFontSize.value));
    }
    if (lyricsBlurEnabled.present) {
      map['lyrics_blur_enabled'] = Variable<bool>(lyricsBlurEnabled.value);
    }
    if (lyricsHighlightWords.present) {
      map['lyrics_highlight_words'] =
          Variable<bool>(lyricsHighlightWords.value);
    }
    if (useSystemFont.present) {
      map['use_system_font'] = Variable<bool>(useSystemFont.value);
    }
    if (playLogThreshold.present) {
      map['play_log_threshold'] = Variable<String>($AppPreferencesTableTable
          .$converterplayLogThreshold
          .toSql(playLogThreshold.value));
    }
    if (playLogThresholdPercent.present) {
      map['play_log_threshold_percent'] =
          Variable<int>(playLogThresholdPercent.value);
    }
    if (playLogMaxCapMinutes.present) {
      map['play_log_max_cap_minutes'] =
          Variable<int>(playLogMaxCapMinutes.value);
    }
    if (playLogMaxCapSeconds.present) {
      map['play_log_max_cap_seconds'] =
          Variable<int>(playLogMaxCapSeconds.value);
    }
    if (notificationShowLike.present) {
      map['notification_show_like'] =
          Variable<bool>(notificationShowLike.value);
    }
    if (notificationShowDislike.present) {
      map['notification_show_dislike'] =
          Variable<bool>(notificationShowDislike.value);
    }
    if (notificationShowShuffle.present) {
      map['notification_show_shuffle'] =
          Variable<bool>(notificationShowShuffle.value);
    }
    if (notificationShowRepeat.present) {
      map['notification_show_repeat'] =
          Variable<bool>(notificationShowRepeat.value);
    }
    if (notificationShowClose.present) {
      map['notification_show_close'] =
          Variable<bool>(notificationShowClose.value);
    }
    if (notificationLeftAction.present) {
      map['notification_left_action'] = Variable<String>(
          $AppPreferencesTableTable.$converternotificationLeftAction
              .toSql(notificationLeftAction.value));
    }
    if (notificationRightAction.present) {
      map['notification_right_action'] = Variable<String>(
          $AppPreferencesTableTable.$converternotificationRightAction
              .toSql(notificationRightAction.value));
    }
    if (stopOnTaskRemoved.present) {
      map['stop_on_task_removed'] = Variable<bool>(stopOnTaskRemoved.value);
    }
    if (minimizeToTrayOnClose.present) {
      map['minimize_to_tray_on_close'] =
          Variable<bool>(minimizeToTrayOnClose.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppPreferencesTableCompanion(')
          ..write('id: $id, ')
          ..write('isOnboardingCompleted: $isOnboardingCompleted, ')
          ..write('performanceProfile: $performanceProfile, ')
          ..write('themeMode: $themeMode, ')
          ..write('lyricsAlignment: $lyricsAlignment, ')
          ..write('lyricsFontSize: $lyricsFontSize, ')
          ..write('lyricsBlurEnabled: $lyricsBlurEnabled, ')
          ..write('lyricsHighlightWords: $lyricsHighlightWords, ')
          ..write('useSystemFont: $useSystemFont, ')
          ..write('playLogThreshold: $playLogThreshold, ')
          ..write('playLogThresholdPercent: $playLogThresholdPercent, ')
          ..write('playLogMaxCapMinutes: $playLogMaxCapMinutes, ')
          ..write('playLogMaxCapSeconds: $playLogMaxCapSeconds, ')
          ..write('notificationShowLike: $notificationShowLike, ')
          ..write('notificationShowDislike: $notificationShowDislike, ')
          ..write('notificationShowShuffle: $notificationShowShuffle, ')
          ..write('notificationShowRepeat: $notificationShowRepeat, ')
          ..write('notificationShowClose: $notificationShowClose, ')
          ..write('notificationLeftAction: $notificationLeftAction, ')
          ..write('notificationRightAction: $notificationRightAction, ')
          ..write('stopOnTaskRemoved: $stopOnTaskRemoved, ')
          ..write('minimizeToTrayOnClose: $minimizeToTrayOnClose')
          ..write(')'))
        .toString();
  }
}

class $IndexedFoldersTable extends IndexedFolders
    with TableInfo<$IndexedFoldersTable, IndexedFolderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndexedFoldersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
      'path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dateAddedUtcMsMeta =
      const VerificationMeta('dateAddedUtcMs');
  @override
  late final GeneratedColumn<int> dateAddedUtcMs = GeneratedColumn<int>(
      'date_added_utc_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [path, dateAddedUtcMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'indexed_folders';
  @override
  VerificationContext validateIntegrity(Insertable<IndexedFolderRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('path')) {
      context.handle(
          _pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('date_added_utc_ms')) {
      context.handle(
          _dateAddedUtcMsMeta,
          dateAddedUtcMs.isAcceptableOrUnknown(
              data['date_added_utc_ms']!, _dateAddedUtcMsMeta));
    } else if (isInserting) {
      context.missing(_dateAddedUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {path};
  @override
  IndexedFolderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndexedFolderRow(
      path: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      dateAddedUtcMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}date_added_utc_ms'])!,
    );
  }

  @override
  $IndexedFoldersTable createAlias(String alias) {
    return $IndexedFoldersTable(attachedDatabase, alias);
  }
}

class IndexedFolderRow extends DataClass
    implements Insertable<IndexedFolderRow> {
  final String path;
  final int dateAddedUtcMs;
  const IndexedFolderRow({required this.path, required this.dateAddedUtcMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['path'] = Variable<String>(path);
    map['date_added_utc_ms'] = Variable<int>(dateAddedUtcMs);
    return map;
  }

  IndexedFoldersCompanion toCompanion(bool nullToAbsent) {
    return IndexedFoldersCompanion(
      path: Value(path),
      dateAddedUtcMs: Value(dateAddedUtcMs),
    );
  }

  factory IndexedFolderRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndexedFolderRow(
      path: serializer.fromJson<String>(json['path']),
      dateAddedUtcMs: serializer.fromJson<int>(json['dateAddedUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'path': serializer.toJson<String>(path),
      'dateAddedUtcMs': serializer.toJson<int>(dateAddedUtcMs),
    };
  }

  IndexedFolderRow copyWith({String? path, int? dateAddedUtcMs}) =>
      IndexedFolderRow(
        path: path ?? this.path,
        dateAddedUtcMs: dateAddedUtcMs ?? this.dateAddedUtcMs,
      );
  IndexedFolderRow copyWithCompanion(IndexedFoldersCompanion data) {
    return IndexedFolderRow(
      path: data.path.present ? data.path.value : this.path,
      dateAddedUtcMs: data.dateAddedUtcMs.present
          ? data.dateAddedUtcMs.value
          : this.dateAddedUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndexedFolderRow(')
          ..write('path: $path, ')
          ..write('dateAddedUtcMs: $dateAddedUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(path, dateAddedUtcMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndexedFolderRow &&
          other.path == this.path &&
          other.dateAddedUtcMs == this.dateAddedUtcMs);
}

class IndexedFoldersCompanion extends UpdateCompanion<IndexedFolderRow> {
  final Value<String> path;
  final Value<int> dateAddedUtcMs;
  final Value<int> rowid;
  const IndexedFoldersCompanion({
    this.path = const Value.absent(),
    this.dateAddedUtcMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndexedFoldersCompanion.insert({
    required String path,
    required int dateAddedUtcMs,
    this.rowid = const Value.absent(),
  })  : path = Value(path),
        dateAddedUtcMs = Value(dateAddedUtcMs);
  static Insertable<IndexedFolderRow> custom({
    Expression<String>? path,
    Expression<int>? dateAddedUtcMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (path != null) 'path': path,
      if (dateAddedUtcMs != null) 'date_added_utc_ms': dateAddedUtcMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndexedFoldersCompanion copyWith(
      {Value<String>? path, Value<int>? dateAddedUtcMs, Value<int>? rowid}) {
    return IndexedFoldersCompanion(
      path: path ?? this.path,
      dateAddedUtcMs: dateAddedUtcMs ?? this.dateAddedUtcMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (dateAddedUtcMs.present) {
      map['date_added_utc_ms'] = Variable<int>(dateAddedUtcMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndexedFoldersCompanion(')
          ..write('path: $path, ')
          ..write('dateAddedUtcMs: $dateAddedUtcMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExcludedFoldersTable extends ExcludedFolders
    with TableInfo<$ExcludedFoldersTable, ExcludedFolderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExcludedFoldersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
      'path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dateAddedUtcMsMeta =
      const VerificationMeta('dateAddedUtcMs');
  @override
  late final GeneratedColumn<int> dateAddedUtcMs = GeneratedColumn<int>(
      'date_added_utc_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [path, dateAddedUtcMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'excluded_folders';
  @override
  VerificationContext validateIntegrity(Insertable<ExcludedFolderRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('path')) {
      context.handle(
          _pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('date_added_utc_ms')) {
      context.handle(
          _dateAddedUtcMsMeta,
          dateAddedUtcMs.isAcceptableOrUnknown(
              data['date_added_utc_ms']!, _dateAddedUtcMsMeta));
    } else if (isInserting) {
      context.missing(_dateAddedUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {path};
  @override
  ExcludedFolderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExcludedFolderRow(
      path: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      dateAddedUtcMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}date_added_utc_ms'])!,
    );
  }

  @override
  $ExcludedFoldersTable createAlias(String alias) {
    return $ExcludedFoldersTable(attachedDatabase, alias);
  }
}

class ExcludedFolderRow extends DataClass
    implements Insertable<ExcludedFolderRow> {
  final String path;
  final int dateAddedUtcMs;
  const ExcludedFolderRow({required this.path, required this.dateAddedUtcMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['path'] = Variable<String>(path);
    map['date_added_utc_ms'] = Variable<int>(dateAddedUtcMs);
    return map;
  }

  ExcludedFoldersCompanion toCompanion(bool nullToAbsent) {
    return ExcludedFoldersCompanion(
      path: Value(path),
      dateAddedUtcMs: Value(dateAddedUtcMs),
    );
  }

  factory ExcludedFolderRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExcludedFolderRow(
      path: serializer.fromJson<String>(json['path']),
      dateAddedUtcMs: serializer.fromJson<int>(json['dateAddedUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'path': serializer.toJson<String>(path),
      'dateAddedUtcMs': serializer.toJson<int>(dateAddedUtcMs),
    };
  }

  ExcludedFolderRow copyWith({String? path, int? dateAddedUtcMs}) =>
      ExcludedFolderRow(
        path: path ?? this.path,
        dateAddedUtcMs: dateAddedUtcMs ?? this.dateAddedUtcMs,
      );
  ExcludedFolderRow copyWithCompanion(ExcludedFoldersCompanion data) {
    return ExcludedFolderRow(
      path: data.path.present ? data.path.value : this.path,
      dateAddedUtcMs: data.dateAddedUtcMs.present
          ? data.dateAddedUtcMs.value
          : this.dateAddedUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExcludedFolderRow(')
          ..write('path: $path, ')
          ..write('dateAddedUtcMs: $dateAddedUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(path, dateAddedUtcMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExcludedFolderRow &&
          other.path == this.path &&
          other.dateAddedUtcMs == this.dateAddedUtcMs);
}

class ExcludedFoldersCompanion extends UpdateCompanion<ExcludedFolderRow> {
  final Value<String> path;
  final Value<int> dateAddedUtcMs;
  final Value<int> rowid;
  const ExcludedFoldersCompanion({
    this.path = const Value.absent(),
    this.dateAddedUtcMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExcludedFoldersCompanion.insert({
    required String path,
    required int dateAddedUtcMs,
    this.rowid = const Value.absent(),
  })  : path = Value(path),
        dateAddedUtcMs = Value(dateAddedUtcMs);
  static Insertable<ExcludedFolderRow> custom({
    Expression<String>? path,
    Expression<int>? dateAddedUtcMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (path != null) 'path': path,
      if (dateAddedUtcMs != null) 'date_added_utc_ms': dateAddedUtcMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExcludedFoldersCompanion copyWith(
      {Value<String>? path, Value<int>? dateAddedUtcMs, Value<int>? rowid}) {
    return ExcludedFoldersCompanion(
      path: path ?? this.path,
      dateAddedUtcMs: dateAddedUtcMs ?? this.dateAddedUtcMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (dateAddedUtcMs.present) {
      map['date_added_utc_ms'] = Variable<int>(dateAddedUtcMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExcludedFoldersCompanion(')
          ..write('path: $path, ')
          ..write('dateAddedUtcMs: $dateAddedUtcMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SongsTable songs = $SongsTable(this);
  late final $PlaybackQueuesTable playbackQueues = $PlaybackQueuesTable(this);
  late final $QueueSongsTable queueSongs = $QueueSongsTable(this);
  late final $PlaybackSettingsTableTable playbackSettingsTable =
      $PlaybackSettingsTableTable(this);
  late final $ActiveSessionTableTable activeSessionTable =
      $ActiveSessionTableTable(this);
  late final $PlaylistsTable playlists = $PlaylistsTable(this);
  late final $PlaylistSongsTable playlistSongs = $PlaylistSongsTable(this);
  late final $PlaybackHistoryTable playbackHistory =
      $PlaybackHistoryTable(this);
  late final $ItemInteractionsTable itemInteractions =
      $ItemInteractionsTable(this);
  late final $AppPreferencesTableTable appPreferencesTable =
      $AppPreferencesTableTable(this);
  late final $IndexedFoldersTable indexedFolders = $IndexedFoldersTable(this);
  late final $ExcludedFoldersTable excludedFolders =
      $ExcludedFoldersTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        songs,
        playbackQueues,
        queueSongs,
        playbackSettingsTable,
        activeSessionTable,
        playlists,
        playlistSongs,
        playbackHistory,
        itemInteractions,
        appPreferencesTable,
        indexedFolders,
        excludedFolders
      ];
}

typedef $$SongsTableCreateCompanionBuilder = SongsCompanion Function({
  Value<int> id,
  required String title,
  required String trackArtistId,
  Value<String?> albumArtistId,
  Value<String?> albumId,
  Value<int?> trackNumber,
  Value<int?> trackTotal,
  Value<int?> discNumber,
  Value<int?> discTotal,
  required int durationMs,
  required String filePath,
  required AudioFormat format,
  required int fileSizeBytes,
  Value<int> fileModifiedUtcMs,
  required List<String> genreNames,
  Value<int?> year,
  Value<String?> coverArtPath,
  Value<int> leadingSilenceMs,
  Value<int> trailingSilenceMs,
  Value<double?> replayGainTrackDb,
  Value<double?> replayGainAlbumDb,
  required int dateAddedUtcMs,
  Value<bool> isMissing,
  Value<int> lyricOffsetMs,
  Value<bool> hasNoCover,
  Value<String> sectionKey,
  Value<String?> composer,
  Value<String?> publisher,
  Value<String?> copyright,
  Value<String?> isrc,
  Value<String?> upc,
  Value<String?> comment,
  Value<bool?> isExplicit,
});
typedef $$SongsTableUpdateCompanionBuilder = SongsCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<String> trackArtistId,
  Value<String?> albumArtistId,
  Value<String?> albumId,
  Value<int?> trackNumber,
  Value<int?> trackTotal,
  Value<int?> discNumber,
  Value<int?> discTotal,
  Value<int> durationMs,
  Value<String> filePath,
  Value<AudioFormat> format,
  Value<int> fileSizeBytes,
  Value<int> fileModifiedUtcMs,
  Value<List<String>> genreNames,
  Value<int?> year,
  Value<String?> coverArtPath,
  Value<int> leadingSilenceMs,
  Value<int> trailingSilenceMs,
  Value<double?> replayGainTrackDb,
  Value<double?> replayGainAlbumDb,
  Value<int> dateAddedUtcMs,
  Value<bool> isMissing,
  Value<int> lyricOffsetMs,
  Value<bool> hasNoCover,
  Value<String> sectionKey,
  Value<String?> composer,
  Value<String?> publisher,
  Value<String?> copyright,
  Value<String?> isrc,
  Value<String?> upc,
  Value<String?> comment,
  Value<bool?> isExplicit,
});

final class $$SongsTableReferences
    extends BaseReferences<_$AppDatabase, $SongsTable, SongRow> {
  $$SongsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$QueueSongsTable, List<QueueSongRow>>
      _queueSongsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.queueSongs,
              aliasName: 'songs__id__queue_songs__song_id');

  $$QueueSongsTableProcessedTableManager get queueSongsRefs {
    final manager = $$QueueSongsTableTableManager($_db, $_db.queueSongs)
        .filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_queueSongsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PlaylistSongsTable, List<PlaylistSongRow>>
      _playlistSongsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.playlistSongs,
              aliasName: 'songs__id__playlist_songs__song_id');

  $$PlaylistSongsTableProcessedTableManager get playlistSongsRefs {
    final manager = $$PlaylistSongsTableTableManager($_db, $_db.playlistSongs)
        .filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_playlistSongsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PlaybackHistoryTable, List<PlaybackHistoryRow>>
      _playbackHistoryRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.playbackHistory,
              aliasName: 'songs__id__playback_history__song_id');

  $$PlaybackHistoryTableProcessedTableManager get playbackHistoryRefs {
    final manager =
        $$PlaybackHistoryTableTableManager($_db, $_db.playbackHistory)
            .filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_playbackHistoryRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SongsTableFilterComposer extends Composer<_$AppDatabase, $SongsTable> {
  $$SongsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get trackArtistId => $composableBuilder(
      column: $table.trackArtistId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get albumArtistId => $composableBuilder(
      column: $table.albumArtistId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get albumId => $composableBuilder(
      column: $table.albumId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get trackNumber => $composableBuilder(
      column: $table.trackNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get trackTotal => $composableBuilder(
      column: $table.trackTotal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get discNumber => $composableBuilder(
      column: $table.discNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get discTotal => $composableBuilder(
      column: $table.discTotal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get filePath => $composableBuilder(
      column: $table.filePath, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<AudioFormat, AudioFormat, String> get format =>
      $composableBuilder(
          column: $table.format,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get fileSizeBytes => $composableBuilder(
      column: $table.fileSizeBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fileModifiedUtcMs => $composableBuilder(
      column: $table.fileModifiedUtcMs,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
      get genreNames => $composableBuilder(
          column: $table.genreNames,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get year => $composableBuilder(
      column: $table.year, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coverArtPath => $composableBuilder(
      column: $table.coverArtPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get leadingSilenceMs => $composableBuilder(
      column: $table.leadingSilenceMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get trailingSilenceMs => $composableBuilder(
      column: $table.trailingSilenceMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get replayGainTrackDb => $composableBuilder(
      column: $table.replayGainTrackDb,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get replayGainAlbumDb => $composableBuilder(
      column: $table.replayGainAlbumDb,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dateAddedUtcMs => $composableBuilder(
      column: $table.dateAddedUtcMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isMissing => $composableBuilder(
      column: $table.isMissing, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lyricOffsetMs => $composableBuilder(
      column: $table.lyricOffsetMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get hasNoCover => $composableBuilder(
      column: $table.hasNoCover, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sectionKey => $composableBuilder(
      column: $table.sectionKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get composer => $composableBuilder(
      column: $table.composer, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get publisher => $composableBuilder(
      column: $table.publisher, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get copyright => $composableBuilder(
      column: $table.copyright, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get isrc => $composableBuilder(
      column: $table.isrc, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get upc => $composableBuilder(
      column: $table.upc, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get comment => $composableBuilder(
      column: $table.comment, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isExplicit => $composableBuilder(
      column: $table.isExplicit, builder: (column) => ColumnFilters(column));

  Expression<bool> queueSongsRefs(
      Expression<bool> Function($$QueueSongsTableFilterComposer f) f) {
    final $$QueueSongsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.queueSongs,
        getReferencedColumn: (t) => t.songId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$QueueSongsTableFilterComposer(
              $db: $db,
              $table: $db.queueSongs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> playlistSongsRefs(
      Expression<bool> Function($$PlaylistSongsTableFilterComposer f) f) {
    final $$PlaylistSongsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.playlistSongs,
        getReferencedColumn: (t) => t.songId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaylistSongsTableFilterComposer(
              $db: $db,
              $table: $db.playlistSongs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> playbackHistoryRefs(
      Expression<bool> Function($$PlaybackHistoryTableFilterComposer f) f) {
    final $$PlaybackHistoryTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.playbackHistory,
        getReferencedColumn: (t) => t.songId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaybackHistoryTableFilterComposer(
              $db: $db,
              $table: $db.playbackHistory,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$SongsTableOrderingComposer
    extends Composer<_$AppDatabase, $SongsTable> {
  $$SongsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get trackArtistId => $composableBuilder(
      column: $table.trackArtistId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get albumArtistId => $composableBuilder(
      column: $table.albumArtistId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get albumId => $composableBuilder(
      column: $table.albumId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get trackNumber => $composableBuilder(
      column: $table.trackNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get trackTotal => $composableBuilder(
      column: $table.trackTotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get discNumber => $composableBuilder(
      column: $table.discNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get discTotal => $composableBuilder(
      column: $table.discTotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get filePath => $composableBuilder(
      column: $table.filePath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get format => $composableBuilder(
      column: $table.format, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fileSizeBytes => $composableBuilder(
      column: $table.fileSizeBytes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fileModifiedUtcMs => $composableBuilder(
      column: $table.fileModifiedUtcMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get genreNames => $composableBuilder(
      column: $table.genreNames, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get year => $composableBuilder(
      column: $table.year, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coverArtPath => $composableBuilder(
      column: $table.coverArtPath,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get leadingSilenceMs => $composableBuilder(
      column: $table.leadingSilenceMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get trailingSilenceMs => $composableBuilder(
      column: $table.trailingSilenceMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get replayGainTrackDb => $composableBuilder(
      column: $table.replayGainTrackDb,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get replayGainAlbumDb => $composableBuilder(
      column: $table.replayGainAlbumDb,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dateAddedUtcMs => $composableBuilder(
      column: $table.dateAddedUtcMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isMissing => $composableBuilder(
      column: $table.isMissing, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lyricOffsetMs => $composableBuilder(
      column: $table.lyricOffsetMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get hasNoCover => $composableBuilder(
      column: $table.hasNoCover, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sectionKey => $composableBuilder(
      column: $table.sectionKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get composer => $composableBuilder(
      column: $table.composer, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get publisher => $composableBuilder(
      column: $table.publisher, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get copyright => $composableBuilder(
      column: $table.copyright, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get isrc => $composableBuilder(
      column: $table.isrc, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get upc => $composableBuilder(
      column: $table.upc, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get comment => $composableBuilder(
      column: $table.comment, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isExplicit => $composableBuilder(
      column: $table.isExplicit, builder: (column) => ColumnOrderings(column));
}

class $$SongsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongsTable> {
  $$SongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get trackArtistId => $composableBuilder(
      column: $table.trackArtistId, builder: (column) => column);

  GeneratedColumn<String> get albumArtistId => $composableBuilder(
      column: $table.albumArtistId, builder: (column) => column);

  GeneratedColumn<String> get albumId =>
      $composableBuilder(column: $table.albumId, builder: (column) => column);

  GeneratedColumn<int> get trackNumber => $composableBuilder(
      column: $table.trackNumber, builder: (column) => column);

  GeneratedColumn<int> get trackTotal => $composableBuilder(
      column: $table.trackTotal, builder: (column) => column);

  GeneratedColumn<int> get discNumber => $composableBuilder(
      column: $table.discNumber, builder: (column) => column);

  GeneratedColumn<int> get discTotal =>
      $composableBuilder(column: $table.discTotal, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AudioFormat, String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<int> get fileSizeBytes => $composableBuilder(
      column: $table.fileSizeBytes, builder: (column) => column);

  GeneratedColumn<int> get fileModifiedUtcMs => $composableBuilder(
      column: $table.fileModifiedUtcMs, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get genreNames =>
      $composableBuilder(
          column: $table.genreNames, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get coverArtPath => $composableBuilder(
      column: $table.coverArtPath, builder: (column) => column);

  GeneratedColumn<int> get leadingSilenceMs => $composableBuilder(
      column: $table.leadingSilenceMs, builder: (column) => column);

  GeneratedColumn<int> get trailingSilenceMs => $composableBuilder(
      column: $table.trailingSilenceMs, builder: (column) => column);

  GeneratedColumn<double> get replayGainTrackDb => $composableBuilder(
      column: $table.replayGainTrackDb, builder: (column) => column);

  GeneratedColumn<double> get replayGainAlbumDb => $composableBuilder(
      column: $table.replayGainAlbumDb, builder: (column) => column);

  GeneratedColumn<int> get dateAddedUtcMs => $composableBuilder(
      column: $table.dateAddedUtcMs, builder: (column) => column);

  GeneratedColumn<bool> get isMissing =>
      $composableBuilder(column: $table.isMissing, builder: (column) => column);

  GeneratedColumn<int> get lyricOffsetMs => $composableBuilder(
      column: $table.lyricOffsetMs, builder: (column) => column);

  GeneratedColumn<bool> get hasNoCover => $composableBuilder(
      column: $table.hasNoCover, builder: (column) => column);

  GeneratedColumn<String> get sectionKey => $composableBuilder(
      column: $table.sectionKey, builder: (column) => column);

  GeneratedColumn<String> get composer =>
      $composableBuilder(column: $table.composer, builder: (column) => column);

  GeneratedColumn<String> get publisher =>
      $composableBuilder(column: $table.publisher, builder: (column) => column);

  GeneratedColumn<String> get copyright =>
      $composableBuilder(column: $table.copyright, builder: (column) => column);

  GeneratedColumn<String> get isrc =>
      $composableBuilder(column: $table.isrc, builder: (column) => column);

  GeneratedColumn<String> get upc =>
      $composableBuilder(column: $table.upc, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<bool> get isExplicit => $composableBuilder(
      column: $table.isExplicit, builder: (column) => column);

  Expression<T> queueSongsRefs<T extends Object>(
      Expression<T> Function($$QueueSongsTableAnnotationComposer a) f) {
    final $$QueueSongsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.queueSongs,
        getReferencedColumn: (t) => t.songId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$QueueSongsTableAnnotationComposer(
              $db: $db,
              $table: $db.queueSongs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> playlistSongsRefs<T extends Object>(
      Expression<T> Function($$PlaylistSongsTableAnnotationComposer a) f) {
    final $$PlaylistSongsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.playlistSongs,
        getReferencedColumn: (t) => t.songId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaylistSongsTableAnnotationComposer(
              $db: $db,
              $table: $db.playlistSongs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> playbackHistoryRefs<T extends Object>(
      Expression<T> Function($$PlaybackHistoryTableAnnotationComposer a) f) {
    final $$PlaybackHistoryTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.playbackHistory,
        getReferencedColumn: (t) => t.songId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaybackHistoryTableAnnotationComposer(
              $db: $db,
              $table: $db.playbackHistory,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$SongsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SongsTable,
    SongRow,
    $$SongsTableFilterComposer,
    $$SongsTableOrderingComposer,
    $$SongsTableAnnotationComposer,
    $$SongsTableCreateCompanionBuilder,
    $$SongsTableUpdateCompanionBuilder,
    (SongRow, $$SongsTableReferences),
    SongRow,
    PrefetchHooks Function(
        {bool queueSongsRefs,
        bool playlistSongsRefs,
        bool playbackHistoryRefs})> {
  $$SongsTableTableManager(_$AppDatabase db, $SongsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> trackArtistId = const Value.absent(),
            Value<String?> albumArtistId = const Value.absent(),
            Value<String?> albumId = const Value.absent(),
            Value<int?> trackNumber = const Value.absent(),
            Value<int?> trackTotal = const Value.absent(),
            Value<int?> discNumber = const Value.absent(),
            Value<int?> discTotal = const Value.absent(),
            Value<int> durationMs = const Value.absent(),
            Value<String> filePath = const Value.absent(),
            Value<AudioFormat> format = const Value.absent(),
            Value<int> fileSizeBytes = const Value.absent(),
            Value<int> fileModifiedUtcMs = const Value.absent(),
            Value<List<String>> genreNames = const Value.absent(),
            Value<int?> year = const Value.absent(),
            Value<String?> coverArtPath = const Value.absent(),
            Value<int> leadingSilenceMs = const Value.absent(),
            Value<int> trailingSilenceMs = const Value.absent(),
            Value<double?> replayGainTrackDb = const Value.absent(),
            Value<double?> replayGainAlbumDb = const Value.absent(),
            Value<int> dateAddedUtcMs = const Value.absent(),
            Value<bool> isMissing = const Value.absent(),
            Value<int> lyricOffsetMs = const Value.absent(),
            Value<bool> hasNoCover = const Value.absent(),
            Value<String> sectionKey = const Value.absent(),
            Value<String?> composer = const Value.absent(),
            Value<String?> publisher = const Value.absent(),
            Value<String?> copyright = const Value.absent(),
            Value<String?> isrc = const Value.absent(),
            Value<String?> upc = const Value.absent(),
            Value<String?> comment = const Value.absent(),
            Value<bool?> isExplicit = const Value.absent(),
          }) =>
              SongsCompanion(
            id: id,
            title: title,
            trackArtistId: trackArtistId,
            albumArtistId: albumArtistId,
            albumId: albumId,
            trackNumber: trackNumber,
            trackTotal: trackTotal,
            discNumber: discNumber,
            discTotal: discTotal,
            durationMs: durationMs,
            filePath: filePath,
            format: format,
            fileSizeBytes: fileSizeBytes,
            fileModifiedUtcMs: fileModifiedUtcMs,
            genreNames: genreNames,
            year: year,
            coverArtPath: coverArtPath,
            leadingSilenceMs: leadingSilenceMs,
            trailingSilenceMs: trailingSilenceMs,
            replayGainTrackDb: replayGainTrackDb,
            replayGainAlbumDb: replayGainAlbumDb,
            dateAddedUtcMs: dateAddedUtcMs,
            isMissing: isMissing,
            lyricOffsetMs: lyricOffsetMs,
            hasNoCover: hasNoCover,
            sectionKey: sectionKey,
            composer: composer,
            publisher: publisher,
            copyright: copyright,
            isrc: isrc,
            upc: upc,
            comment: comment,
            isExplicit: isExplicit,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String title,
            required String trackArtistId,
            Value<String?> albumArtistId = const Value.absent(),
            Value<String?> albumId = const Value.absent(),
            Value<int?> trackNumber = const Value.absent(),
            Value<int?> trackTotal = const Value.absent(),
            Value<int?> discNumber = const Value.absent(),
            Value<int?> discTotal = const Value.absent(),
            required int durationMs,
            required String filePath,
            required AudioFormat format,
            required int fileSizeBytes,
            Value<int> fileModifiedUtcMs = const Value.absent(),
            required List<String> genreNames,
            Value<int?> year = const Value.absent(),
            Value<String?> coverArtPath = const Value.absent(),
            Value<int> leadingSilenceMs = const Value.absent(),
            Value<int> trailingSilenceMs = const Value.absent(),
            Value<double?> replayGainTrackDb = const Value.absent(),
            Value<double?> replayGainAlbumDb = const Value.absent(),
            required int dateAddedUtcMs,
            Value<bool> isMissing = const Value.absent(),
            Value<int> lyricOffsetMs = const Value.absent(),
            Value<bool> hasNoCover = const Value.absent(),
            Value<String> sectionKey = const Value.absent(),
            Value<String?> composer = const Value.absent(),
            Value<String?> publisher = const Value.absent(),
            Value<String?> copyright = const Value.absent(),
            Value<String?> isrc = const Value.absent(),
            Value<String?> upc = const Value.absent(),
            Value<String?> comment = const Value.absent(),
            Value<bool?> isExplicit = const Value.absent(),
          }) =>
              SongsCompanion.insert(
            id: id,
            title: title,
            trackArtistId: trackArtistId,
            albumArtistId: albumArtistId,
            albumId: albumId,
            trackNumber: trackNumber,
            trackTotal: trackTotal,
            discNumber: discNumber,
            discTotal: discTotal,
            durationMs: durationMs,
            filePath: filePath,
            format: format,
            fileSizeBytes: fileSizeBytes,
            fileModifiedUtcMs: fileModifiedUtcMs,
            genreNames: genreNames,
            year: year,
            coverArtPath: coverArtPath,
            leadingSilenceMs: leadingSilenceMs,
            trailingSilenceMs: trailingSilenceMs,
            replayGainTrackDb: replayGainTrackDb,
            replayGainAlbumDb: replayGainAlbumDb,
            dateAddedUtcMs: dateAddedUtcMs,
            isMissing: isMissing,
            lyricOffsetMs: lyricOffsetMs,
            hasNoCover: hasNoCover,
            sectionKey: sectionKey,
            composer: composer,
            publisher: publisher,
            copyright: copyright,
            isrc: isrc,
            upc: upc,
            comment: comment,
            isExplicit: isExplicit,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $$SongsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {queueSongsRefs = false,
              playlistSongsRefs = false,
              playbackHistoryRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (queueSongsRefs) db.queueSongs,
                if (playlistSongsRefs) db.playlistSongs,
                if (playbackHistoryRefs) db.playbackHistory
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (queueSongsRefs)
                    await $_getPrefetchedData<SongRow, $SongsTable,
                            QueueSongRow>(
                        currentTable: table,
                        referencedTable:
                            $$SongsTableReferences._queueSongsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$SongsTableReferences(db, table, p0)
                                .queueSongsRefs,
                        referencedItemsForCurrentItem: (item,
                                referencedItems) =>
                            referencedItems.where((e) => e.songId == item.id),
                        typedResults: items),
                  if (playlistSongsRefs)
                    await $_getPrefetchedData<SongRow, $SongsTable,
                            PlaylistSongRow>(
                        currentTable: table,
                        referencedTable:
                            $$SongsTableReferences._playlistSongsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$SongsTableReferences(db, table, p0)
                                .playlistSongsRefs,
                        referencedItemsForCurrentItem: (item,
                                referencedItems) =>
                            referencedItems.where((e) => e.songId == item.id),
                        typedResults: items),
                  if (playbackHistoryRefs)
                    await $_getPrefetchedData<SongRow, $SongsTable,
                            PlaybackHistoryRow>(
                        currentTable: table,
                        referencedTable: $$SongsTableReferences
                            ._playbackHistoryRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$SongsTableReferences(db, table, p0)
                                .playbackHistoryRefs,
                        referencedItemsForCurrentItem: (item,
                                referencedItems) =>
                            referencedItems.where((e) => e.songId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$SongsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SongsTable,
    SongRow,
    $$SongsTableFilterComposer,
    $$SongsTableOrderingComposer,
    $$SongsTableAnnotationComposer,
    $$SongsTableCreateCompanionBuilder,
    $$SongsTableUpdateCompanionBuilder,
    (SongRow, $$SongsTableReferences),
    SongRow,
    PrefetchHooks Function(
        {bool queueSongsRefs,
        bool playlistSongsRefs,
        bool playbackHistoryRefs})>;
typedef $$PlaybackQueuesTableCreateCompanionBuilder = PlaybackQueuesCompanion
    Function({
  required String id,
  required int currentIndex,
  required RepeatMode repeatMode,
  required QueueSource source,
  Value<bool> shuffleEnabled,
  Value<int?> preShuffleCurrentIndex,
  Value<int> positionMs,
  Value<String?> name,
  Value<bool> isLocked,
  Value<bool> allowDuplicates,
  Value<bool> albumStraightThrough,
  Value<bool> autoplayEnabled,
  Value<QueueTransitionRule> transitionRule,
  Value<int> rowid,
});
typedef $$PlaybackQueuesTableUpdateCompanionBuilder = PlaybackQueuesCompanion
    Function({
  Value<String> id,
  Value<int> currentIndex,
  Value<RepeatMode> repeatMode,
  Value<QueueSource> source,
  Value<bool> shuffleEnabled,
  Value<int?> preShuffleCurrentIndex,
  Value<int> positionMs,
  Value<String?> name,
  Value<bool> isLocked,
  Value<bool> allowDuplicates,
  Value<bool> albumStraightThrough,
  Value<bool> autoplayEnabled,
  Value<QueueTransitionRule> transitionRule,
  Value<int> rowid,
});

final class $$PlaybackQueuesTableReferences extends BaseReferences<
    _$AppDatabase, $PlaybackQueuesTable, PlaybackQueueRow> {
  $$PlaybackQueuesTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$QueueSongsTable, List<QueueSongRow>>
      _queueSongsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.queueSongs,
              aliasName: 'playback_queues__id__queue_songs__queue_id');

  $$QueueSongsTableProcessedTableManager get queueSongsRefs {
    final manager = $$QueueSongsTableTableManager($_db, $_db.queueSongs)
        .filter((f) => f.queueId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_queueSongsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PlaybackQueuesTableFilterComposer
    extends Composer<_$AppDatabase, $PlaybackQueuesTable> {
  $$PlaybackQueuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get currentIndex => $composableBuilder(
      column: $table.currentIndex, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RepeatMode, RepeatMode, String>
      get repeatMode => $composableBuilder(
          column: $table.repeatMode,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<QueueSource, QueueSource, String> get source =>
      $composableBuilder(
          column: $table.source,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get shuffleEnabled => $composableBuilder(
      column: $table.shuffleEnabled,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get preShuffleCurrentIndex => $composableBuilder(
      column: $table.preShuffleCurrentIndex,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get positionMs => $composableBuilder(
      column: $table.positionMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isLocked => $composableBuilder(
      column: $table.isLocked, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get allowDuplicates => $composableBuilder(
      column: $table.allowDuplicates,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get albumStraightThrough => $composableBuilder(
      column: $table.albumStraightThrough,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get autoplayEnabled => $composableBuilder(
      column: $table.autoplayEnabled,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<QueueTransitionRule, QueueTransitionRule,
          String>
      get transitionRule => $composableBuilder(
          column: $table.transitionRule,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  Expression<bool> queueSongsRefs(
      Expression<bool> Function($$QueueSongsTableFilterComposer f) f) {
    final $$QueueSongsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.queueSongs,
        getReferencedColumn: (t) => t.queueId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$QueueSongsTableFilterComposer(
              $db: $db,
              $table: $db.queueSongs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$PlaybackQueuesTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaybackQueuesTable> {
  $$PlaybackQueuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get currentIndex => $composableBuilder(
      column: $table.currentIndex,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repeatMode => $composableBuilder(
      column: $table.repeatMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get shuffleEnabled => $composableBuilder(
      column: $table.shuffleEnabled,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get preShuffleCurrentIndex => $composableBuilder(
      column: $table.preShuffleCurrentIndex,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get positionMs => $composableBuilder(
      column: $table.positionMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isLocked => $composableBuilder(
      column: $table.isLocked, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get allowDuplicates => $composableBuilder(
      column: $table.allowDuplicates,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get albumStraightThrough => $composableBuilder(
      column: $table.albumStraightThrough,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get autoplayEnabled => $composableBuilder(
      column: $table.autoplayEnabled,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get transitionRule => $composableBuilder(
      column: $table.transitionRule,
      builder: (column) => ColumnOrderings(column));
}

class $$PlaybackQueuesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaybackQueuesTable> {
  $$PlaybackQueuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get currentIndex => $composableBuilder(
      column: $table.currentIndex, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RepeatMode, String> get repeatMode =>
      $composableBuilder(
          column: $table.repeatMode, builder: (column) => column);

  GeneratedColumnWithTypeConverter<QueueSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<bool> get shuffleEnabled => $composableBuilder(
      column: $table.shuffleEnabled, builder: (column) => column);

  GeneratedColumn<int> get preShuffleCurrentIndex => $composableBuilder(
      column: $table.preShuffleCurrentIndex, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
      column: $table.positionMs, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isLocked =>
      $composableBuilder(column: $table.isLocked, builder: (column) => column);

  GeneratedColumn<bool> get allowDuplicates => $composableBuilder(
      column: $table.allowDuplicates, builder: (column) => column);

  GeneratedColumn<bool> get albumStraightThrough => $composableBuilder(
      column: $table.albumStraightThrough, builder: (column) => column);

  GeneratedColumn<bool> get autoplayEnabled => $composableBuilder(
      column: $table.autoplayEnabled, builder: (column) => column);

  GeneratedColumnWithTypeConverter<QueueTransitionRule, String>
      get transitionRule => $composableBuilder(
          column: $table.transitionRule, builder: (column) => column);

  Expression<T> queueSongsRefs<T extends Object>(
      Expression<T> Function($$QueueSongsTableAnnotationComposer a) f) {
    final $$QueueSongsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.queueSongs,
        getReferencedColumn: (t) => t.queueId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$QueueSongsTableAnnotationComposer(
              $db: $db,
              $table: $db.queueSongs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$PlaybackQueuesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlaybackQueuesTable,
    PlaybackQueueRow,
    $$PlaybackQueuesTableFilterComposer,
    $$PlaybackQueuesTableOrderingComposer,
    $$PlaybackQueuesTableAnnotationComposer,
    $$PlaybackQueuesTableCreateCompanionBuilder,
    $$PlaybackQueuesTableUpdateCompanionBuilder,
    (PlaybackQueueRow, $$PlaybackQueuesTableReferences),
    PlaybackQueueRow,
    PrefetchHooks Function({bool queueSongsRefs})> {
  $$PlaybackQueuesTableTableManager(
      _$AppDatabase db, $PlaybackQueuesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackQueuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackQueuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackQueuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<int> currentIndex = const Value.absent(),
            Value<RepeatMode> repeatMode = const Value.absent(),
            Value<QueueSource> source = const Value.absent(),
            Value<bool> shuffleEnabled = const Value.absent(),
            Value<int?> preShuffleCurrentIndex = const Value.absent(),
            Value<int> positionMs = const Value.absent(),
            Value<String?> name = const Value.absent(),
            Value<bool> isLocked = const Value.absent(),
            Value<bool> allowDuplicates = const Value.absent(),
            Value<bool> albumStraightThrough = const Value.absent(),
            Value<bool> autoplayEnabled = const Value.absent(),
            Value<QueueTransitionRule> transitionRule = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PlaybackQueuesCompanion(
            id: id,
            currentIndex: currentIndex,
            repeatMode: repeatMode,
            source: source,
            shuffleEnabled: shuffleEnabled,
            preShuffleCurrentIndex: preShuffleCurrentIndex,
            positionMs: positionMs,
            name: name,
            isLocked: isLocked,
            allowDuplicates: allowDuplicates,
            albumStraightThrough: albumStraightThrough,
            autoplayEnabled: autoplayEnabled,
            transitionRule: transitionRule,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required int currentIndex,
            required RepeatMode repeatMode,
            required QueueSource source,
            Value<bool> shuffleEnabled = const Value.absent(),
            Value<int?> preShuffleCurrentIndex = const Value.absent(),
            Value<int> positionMs = const Value.absent(),
            Value<String?> name = const Value.absent(),
            Value<bool> isLocked = const Value.absent(),
            Value<bool> allowDuplicates = const Value.absent(),
            Value<bool> albumStraightThrough = const Value.absent(),
            Value<bool> autoplayEnabled = const Value.absent(),
            Value<QueueTransitionRule> transitionRule = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PlaybackQueuesCompanion.insert(
            id: id,
            currentIndex: currentIndex,
            repeatMode: repeatMode,
            source: source,
            shuffleEnabled: shuffleEnabled,
            preShuffleCurrentIndex: preShuffleCurrentIndex,
            positionMs: positionMs,
            name: name,
            isLocked: isLocked,
            allowDuplicates: allowDuplicates,
            albumStraightThrough: albumStraightThrough,
            autoplayEnabled: autoplayEnabled,
            transitionRule: transitionRule,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$PlaybackQueuesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({queueSongsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (queueSongsRefs) db.queueSongs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (queueSongsRefs)
                    await $_getPrefetchedData<PlaybackQueueRow,
                            $PlaybackQueuesTable, QueueSongRow>(
                        currentTable: table,
                        referencedTable: $$PlaybackQueuesTableReferences
                            ._queueSongsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PlaybackQueuesTableReferences(db, table, p0)
                                .queueSongsRefs,
                        referencedItemsForCurrentItem: (item,
                                referencedItems) =>
                            referencedItems.where((e) => e.queueId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$PlaybackQueuesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PlaybackQueuesTable,
    PlaybackQueueRow,
    $$PlaybackQueuesTableFilterComposer,
    $$PlaybackQueuesTableOrderingComposer,
    $$PlaybackQueuesTableAnnotationComposer,
    $$PlaybackQueuesTableCreateCompanionBuilder,
    $$PlaybackQueuesTableUpdateCompanionBuilder,
    (PlaybackQueueRow, $$PlaybackQueuesTableReferences),
    PlaybackQueueRow,
    PrefetchHooks Function({bool queueSongsRefs})>;
typedef $$QueueSongsTableCreateCompanionBuilder = QueueSongsCompanion Function({
  required String queueId,
  required String listKind,
  required int position,
  required int songId,
  Value<int> rowid,
});
typedef $$QueueSongsTableUpdateCompanionBuilder = QueueSongsCompanion Function({
  Value<String> queueId,
  Value<String> listKind,
  Value<int> position,
  Value<int> songId,
  Value<int> rowid,
});

final class $$QueueSongsTableReferences
    extends BaseReferences<_$AppDatabase, $QueueSongsTable, QueueSongRow> {
  $$QueueSongsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PlaybackQueuesTable _queueIdTable(_$AppDatabase db) =>
      db.playbackQueues
          .createAlias('queue_songs__queue_id__playback_queues__id');

  $$PlaybackQueuesTableProcessedTableManager get queueId {
    final $_column = $_itemColumn<String>('queue_id')!;

    final manager = $$PlaybackQueuesTableTableManager($_db, $_db.playbackQueues)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_queueIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('queue_songs__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager($_db, $_db.songs)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$QueueSongsTableFilterComposer
    extends Composer<_$AppDatabase, $QueueSongsTable> {
  $$QueueSongsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get listKind => $composableBuilder(
      column: $table.listKind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position => $composableBuilder(
      column: $table.position, builder: (column) => ColumnFilters(column));

  $$PlaybackQueuesTableFilterComposer get queueId {
    final $$PlaybackQueuesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.queueId,
        referencedTable: $db.playbackQueues,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaybackQueuesTableFilterComposer(
              $db: $db,
              $table: $db.playbackQueues,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.songId,
        referencedTable: $db.songs,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SongsTableFilterComposer(
              $db: $db,
              $table: $db.songs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$QueueSongsTableOrderingComposer
    extends Composer<_$AppDatabase, $QueueSongsTable> {
  $$QueueSongsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get listKind => $composableBuilder(
      column: $table.listKind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position => $composableBuilder(
      column: $table.position, builder: (column) => ColumnOrderings(column));

  $$PlaybackQueuesTableOrderingComposer get queueId {
    final $$PlaybackQueuesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.queueId,
        referencedTable: $db.playbackQueues,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaybackQueuesTableOrderingComposer(
              $db: $db,
              $table: $db.playbackQueues,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.songId,
        referencedTable: $db.songs,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SongsTableOrderingComposer(
              $db: $db,
              $table: $db.songs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$QueueSongsTableAnnotationComposer
    extends Composer<_$AppDatabase, $QueueSongsTable> {
  $$QueueSongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get listKind =>
      $composableBuilder(column: $table.listKind, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$PlaybackQueuesTableAnnotationComposer get queueId {
    final $$PlaybackQueuesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.queueId,
        referencedTable: $db.playbackQueues,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaybackQueuesTableAnnotationComposer(
              $db: $db,
              $table: $db.playbackQueues,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.songId,
        referencedTable: $db.songs,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SongsTableAnnotationComposer(
              $db: $db,
              $table: $db.songs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$QueueSongsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $QueueSongsTable,
    QueueSongRow,
    $$QueueSongsTableFilterComposer,
    $$QueueSongsTableOrderingComposer,
    $$QueueSongsTableAnnotationComposer,
    $$QueueSongsTableCreateCompanionBuilder,
    $$QueueSongsTableUpdateCompanionBuilder,
    (QueueSongRow, $$QueueSongsTableReferences),
    QueueSongRow,
    PrefetchHooks Function({bool queueId, bool songId})> {
  $$QueueSongsTableTableManager(_$AppDatabase db, $QueueSongsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QueueSongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QueueSongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QueueSongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> queueId = const Value.absent(),
            Value<String> listKind = const Value.absent(),
            Value<int> position = const Value.absent(),
            Value<int> songId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              QueueSongsCompanion(
            queueId: queueId,
            listKind: listKind,
            position: position,
            songId: songId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String queueId,
            required String listKind,
            required int position,
            required int songId,
            Value<int> rowid = const Value.absent(),
          }) =>
              QueueSongsCompanion.insert(
            queueId: queueId,
            listKind: listKind,
            position: position,
            songId: songId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$QueueSongsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({queueId = false, songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (queueId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.queueId,
                    referencedTable:
                        $$QueueSongsTableReferences._queueIdTable(db),
                    referencedColumn:
                        $$QueueSongsTableReferences._queueIdTable(db).id,
                  ) as T;
                }
                if (songId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.songId,
                    referencedTable:
                        $$QueueSongsTableReferences._songIdTable(db),
                    referencedColumn:
                        $$QueueSongsTableReferences._songIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$QueueSongsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $QueueSongsTable,
    QueueSongRow,
    $$QueueSongsTableFilterComposer,
    $$QueueSongsTableOrderingComposer,
    $$QueueSongsTableAnnotationComposer,
    $$QueueSongsTableCreateCompanionBuilder,
    $$QueueSongsTableUpdateCompanionBuilder,
    (QueueSongRow, $$QueueSongsTableReferences),
    QueueSongRow,
    PrefetchHooks Function({bool queueId, bool songId})>;
typedef $$PlaybackSettingsTableTableCreateCompanionBuilder
    = PlaybackSettingsTableCompanion Function({
  Value<int> id,
  required CrossfadeMode crossfadeMode,
  required int crossfadeDurationMs,
  Value<bool> isAutoDuration,
  required int speedHundredths,
  required bool pitchCorrectionEnabled,
  Value<ReplayGainMode> replayGainMode,
  Value<double> replayGainPreAmpDb,
  Value<bool> replayGainPreventClipping,
  Value<double> volume,
  Value<bool> fineVolumeControl,
  Value<int> loudVolumeWarningPercent,
});
typedef $$PlaybackSettingsTableTableUpdateCompanionBuilder
    = PlaybackSettingsTableCompanion Function({
  Value<int> id,
  Value<CrossfadeMode> crossfadeMode,
  Value<int> crossfadeDurationMs,
  Value<bool> isAutoDuration,
  Value<int> speedHundredths,
  Value<bool> pitchCorrectionEnabled,
  Value<ReplayGainMode> replayGainMode,
  Value<double> replayGainPreAmpDb,
  Value<bool> replayGainPreventClipping,
  Value<double> volume,
  Value<bool> fineVolumeControl,
  Value<int> loudVolumeWarningPercent,
});

class $$PlaybackSettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $PlaybackSettingsTableTable> {
  $$PlaybackSettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<CrossfadeMode, CrossfadeMode, String>
      get crossfadeMode => $composableBuilder(
          column: $table.crossfadeMode,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get crossfadeDurationMs => $composableBuilder(
      column: $table.crossfadeDurationMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isAutoDuration => $composableBuilder(
      column: $table.isAutoDuration,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get speedHundredths => $composableBuilder(
      column: $table.speedHundredths,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get pitchCorrectionEnabled => $composableBuilder(
      column: $table.pitchCorrectionEnabled,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ReplayGainMode, ReplayGainMode, String>
      get replayGainMode => $composableBuilder(
          column: $table.replayGainMode,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get replayGainPreAmpDb => $composableBuilder(
      column: $table.replayGainPreAmpDb,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get replayGainPreventClipping => $composableBuilder(
      column: $table.replayGainPreventClipping,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get volume => $composableBuilder(
      column: $table.volume, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get fineVolumeControl => $composableBuilder(
      column: $table.fineVolumeControl,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get loudVolumeWarningPercent => $composableBuilder(
      column: $table.loudVolumeWarningPercent,
      builder: (column) => ColumnFilters(column));
}

class $$PlaybackSettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaybackSettingsTableTable> {
  $$PlaybackSettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get crossfadeMode => $composableBuilder(
      column: $table.crossfadeMode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get crossfadeDurationMs => $composableBuilder(
      column: $table.crossfadeDurationMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isAutoDuration => $composableBuilder(
      column: $table.isAutoDuration,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get speedHundredths => $composableBuilder(
      column: $table.speedHundredths,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get pitchCorrectionEnabled => $composableBuilder(
      column: $table.pitchCorrectionEnabled,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get replayGainMode => $composableBuilder(
      column: $table.replayGainMode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get replayGainPreAmpDb => $composableBuilder(
      column: $table.replayGainPreAmpDb,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get replayGainPreventClipping => $composableBuilder(
      column: $table.replayGainPreventClipping,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get volume => $composableBuilder(
      column: $table.volume, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get fineVolumeControl => $composableBuilder(
      column: $table.fineVolumeControl,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get loudVolumeWarningPercent => $composableBuilder(
      column: $table.loudVolumeWarningPercent,
      builder: (column) => ColumnOrderings(column));
}

class $$PlaybackSettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaybackSettingsTableTable> {
  $$PlaybackSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CrossfadeMode, String> get crossfadeMode =>
      $composableBuilder(
          column: $table.crossfadeMode, builder: (column) => column);

  GeneratedColumn<int> get crossfadeDurationMs => $composableBuilder(
      column: $table.crossfadeDurationMs, builder: (column) => column);

  GeneratedColumn<bool> get isAutoDuration => $composableBuilder(
      column: $table.isAutoDuration, builder: (column) => column);

  GeneratedColumn<int> get speedHundredths => $composableBuilder(
      column: $table.speedHundredths, builder: (column) => column);

  GeneratedColumn<bool> get pitchCorrectionEnabled => $composableBuilder(
      column: $table.pitchCorrectionEnabled, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ReplayGainMode, String> get replayGainMode =>
      $composableBuilder(
          column: $table.replayGainMode, builder: (column) => column);

  GeneratedColumn<double> get replayGainPreAmpDb => $composableBuilder(
      column: $table.replayGainPreAmpDb, builder: (column) => column);

  GeneratedColumn<bool> get replayGainPreventClipping => $composableBuilder(
      column: $table.replayGainPreventClipping, builder: (column) => column);

  GeneratedColumn<double> get volume =>
      $composableBuilder(column: $table.volume, builder: (column) => column);

  GeneratedColumn<bool> get fineVolumeControl => $composableBuilder(
      column: $table.fineVolumeControl, builder: (column) => column);

  GeneratedColumn<int> get loudVolumeWarningPercent => $composableBuilder(
      column: $table.loudVolumeWarningPercent, builder: (column) => column);
}

class $$PlaybackSettingsTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlaybackSettingsTableTable,
    PlaybackSettingsRow,
    $$PlaybackSettingsTableTableFilterComposer,
    $$PlaybackSettingsTableTableOrderingComposer,
    $$PlaybackSettingsTableTableAnnotationComposer,
    $$PlaybackSettingsTableTableCreateCompanionBuilder,
    $$PlaybackSettingsTableTableUpdateCompanionBuilder,
    (
      PlaybackSettingsRow,
      BaseReferences<_$AppDatabase, $PlaybackSettingsTableTable,
          PlaybackSettingsRow>
    ),
    PlaybackSettingsRow,
    PrefetchHooks Function()> {
  $$PlaybackSettingsTableTableTableManager(
      _$AppDatabase db, $PlaybackSettingsTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackSettingsTableTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackSettingsTableTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackSettingsTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<CrossfadeMode> crossfadeMode = const Value.absent(),
            Value<int> crossfadeDurationMs = const Value.absent(),
            Value<bool> isAutoDuration = const Value.absent(),
            Value<int> speedHundredths = const Value.absent(),
            Value<bool> pitchCorrectionEnabled = const Value.absent(),
            Value<ReplayGainMode> replayGainMode = const Value.absent(),
            Value<double> replayGainPreAmpDb = const Value.absent(),
            Value<bool> replayGainPreventClipping = const Value.absent(),
            Value<double> volume = const Value.absent(),
            Value<bool> fineVolumeControl = const Value.absent(),
            Value<int> loudVolumeWarningPercent = const Value.absent(),
          }) =>
              PlaybackSettingsTableCompanion(
            id: id,
            crossfadeMode: crossfadeMode,
            crossfadeDurationMs: crossfadeDurationMs,
            isAutoDuration: isAutoDuration,
            speedHundredths: speedHundredths,
            pitchCorrectionEnabled: pitchCorrectionEnabled,
            replayGainMode: replayGainMode,
            replayGainPreAmpDb: replayGainPreAmpDb,
            replayGainPreventClipping: replayGainPreventClipping,
            volume: volume,
            fineVolumeControl: fineVolumeControl,
            loudVolumeWarningPercent: loudVolumeWarningPercent,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required CrossfadeMode crossfadeMode,
            required int crossfadeDurationMs,
            Value<bool> isAutoDuration = const Value.absent(),
            required int speedHundredths,
            required bool pitchCorrectionEnabled,
            Value<ReplayGainMode> replayGainMode = const Value.absent(),
            Value<double> replayGainPreAmpDb = const Value.absent(),
            Value<bool> replayGainPreventClipping = const Value.absent(),
            Value<double> volume = const Value.absent(),
            Value<bool> fineVolumeControl = const Value.absent(),
            Value<int> loudVolumeWarningPercent = const Value.absent(),
          }) =>
              PlaybackSettingsTableCompanion.insert(
            id: id,
            crossfadeMode: crossfadeMode,
            crossfadeDurationMs: crossfadeDurationMs,
            isAutoDuration: isAutoDuration,
            speedHundredths: speedHundredths,
            pitchCorrectionEnabled: pitchCorrectionEnabled,
            replayGainMode: replayGainMode,
            replayGainPreAmpDb: replayGainPreAmpDb,
            replayGainPreventClipping: replayGainPreventClipping,
            volume: volume,
            fineVolumeControl: fineVolumeControl,
            loudVolumeWarningPercent: loudVolumeWarningPercent,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PlaybackSettingsTableTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $PlaybackSettingsTableTable,
        PlaybackSettingsRow,
        $$PlaybackSettingsTableTableFilterComposer,
        $$PlaybackSettingsTableTableOrderingComposer,
        $$PlaybackSettingsTableTableAnnotationComposer,
        $$PlaybackSettingsTableTableCreateCompanionBuilder,
        $$PlaybackSettingsTableTableUpdateCompanionBuilder,
        (
          PlaybackSettingsRow,
          BaseReferences<_$AppDatabase, $PlaybackSettingsTableTable,
              PlaybackSettingsRow>
        ),
        PlaybackSettingsRow,
        PrefetchHooks Function()>;
typedef $$ActiveSessionTableTableCreateCompanionBuilder
    = ActiveSessionTableCompanion Function({
  Value<int> id,
  required String activeQueueId,
  required int positionMs,
});
typedef $$ActiveSessionTableTableUpdateCompanionBuilder
    = ActiveSessionTableCompanion Function({
  Value<int> id,
  Value<String> activeQueueId,
  Value<int> positionMs,
});

class $$ActiveSessionTableTableFilterComposer
    extends Composer<_$AppDatabase, $ActiveSessionTableTable> {
  $$ActiveSessionTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get activeQueueId => $composableBuilder(
      column: $table.activeQueueId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get positionMs => $composableBuilder(
      column: $table.positionMs, builder: (column) => ColumnFilters(column));
}

class $$ActiveSessionTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ActiveSessionTableTable> {
  $$ActiveSessionTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get activeQueueId => $composableBuilder(
      column: $table.activeQueueId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get positionMs => $composableBuilder(
      column: $table.positionMs, builder: (column) => ColumnOrderings(column));
}

class $$ActiveSessionTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActiveSessionTableTable> {
  $$ActiveSessionTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get activeQueueId => $composableBuilder(
      column: $table.activeQueueId, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
      column: $table.positionMs, builder: (column) => column);
}

class $$ActiveSessionTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ActiveSessionTableTable,
    ActiveSessionRow,
    $$ActiveSessionTableTableFilterComposer,
    $$ActiveSessionTableTableOrderingComposer,
    $$ActiveSessionTableTableAnnotationComposer,
    $$ActiveSessionTableTableCreateCompanionBuilder,
    $$ActiveSessionTableTableUpdateCompanionBuilder,
    (
      ActiveSessionRow,
      BaseReferences<_$AppDatabase, $ActiveSessionTableTable, ActiveSessionRow>
    ),
    ActiveSessionRow,
    PrefetchHooks Function()> {
  $$ActiveSessionTableTableTableManager(
      _$AppDatabase db, $ActiveSessionTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActiveSessionTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActiveSessionTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActiveSessionTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> activeQueueId = const Value.absent(),
            Value<int> positionMs = const Value.absent(),
          }) =>
              ActiveSessionTableCompanion(
            id: id,
            activeQueueId: activeQueueId,
            positionMs: positionMs,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String activeQueueId,
            required int positionMs,
          }) =>
              ActiveSessionTableCompanion.insert(
            id: id,
            activeQueueId: activeQueueId,
            positionMs: positionMs,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ActiveSessionTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ActiveSessionTableTable,
    ActiveSessionRow,
    $$ActiveSessionTableTableFilterComposer,
    $$ActiveSessionTableTableOrderingComposer,
    $$ActiveSessionTableTableAnnotationComposer,
    $$ActiveSessionTableTableCreateCompanionBuilder,
    $$ActiveSessionTableTableUpdateCompanionBuilder,
    (
      ActiveSessionRow,
      BaseReferences<_$AppDatabase, $ActiveSessionTableTable, ActiveSessionRow>
    ),
    ActiveSessionRow,
    PrefetchHooks Function()>;
typedef $$PlaylistsTableCreateCompanionBuilder = PlaylistsCompanion Function({
  required String id,
  required String name,
  required int dateCreatedUtcMs,
  Value<int> rowid,
});
typedef $$PlaylistsTableUpdateCompanionBuilder = PlaylistsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> dateCreatedUtcMs,
  Value<int> rowid,
});

final class $$PlaylistsTableReferences
    extends BaseReferences<_$AppDatabase, $PlaylistsTable, PlaylistRow> {
  $$PlaylistsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PlaylistSongsTable, List<PlaylistSongRow>>
      _playlistSongsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.playlistSongs,
              aliasName: 'playlists__id__playlist_songs__playlist_id');

  $$PlaylistSongsTableProcessedTableManager get playlistSongsRefs {
    final manager = $$PlaylistSongsTableTableManager($_db, $_db.playlistSongs)
        .filter((f) => f.playlistId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_playlistSongsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PlaylistsTableFilterComposer
    extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dateCreatedUtcMs => $composableBuilder(
      column: $table.dateCreatedUtcMs,
      builder: (column) => ColumnFilters(column));

  Expression<bool> playlistSongsRefs(
      Expression<bool> Function($$PlaylistSongsTableFilterComposer f) f) {
    final $$PlaylistSongsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.playlistSongs,
        getReferencedColumn: (t) => t.playlistId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaylistSongsTableFilterComposer(
              $db: $db,
              $table: $db.playlistSongs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$PlaylistsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dateCreatedUtcMs => $composableBuilder(
      column: $table.dateCreatedUtcMs,
      builder: (column) => ColumnOrderings(column));
}

class $$PlaylistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get dateCreatedUtcMs => $composableBuilder(
      column: $table.dateCreatedUtcMs, builder: (column) => column);

  Expression<T> playlistSongsRefs<T extends Object>(
      Expression<T> Function($$PlaylistSongsTableAnnotationComposer a) f) {
    final $$PlaylistSongsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.playlistSongs,
        getReferencedColumn: (t) => t.playlistId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaylistSongsTableAnnotationComposer(
              $db: $db,
              $table: $db.playlistSongs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$PlaylistsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlaylistsTable,
    PlaylistRow,
    $$PlaylistsTableFilterComposer,
    $$PlaylistsTableOrderingComposer,
    $$PlaylistsTableAnnotationComposer,
    $$PlaylistsTableCreateCompanionBuilder,
    $$PlaylistsTableUpdateCompanionBuilder,
    (PlaylistRow, $$PlaylistsTableReferences),
    PlaylistRow,
    PrefetchHooks Function({bool playlistSongsRefs})> {
  $$PlaylistsTableTableManager(_$AppDatabase db, $PlaylistsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> dateCreatedUtcMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PlaylistsCompanion(
            id: id,
            name: name,
            dateCreatedUtcMs: dateCreatedUtcMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            required int dateCreatedUtcMs,
            Value<int> rowid = const Value.absent(),
          }) =>
              PlaylistsCompanion.insert(
            id: id,
            name: name,
            dateCreatedUtcMs: dateCreatedUtcMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$PlaylistsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({playlistSongsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (playlistSongsRefs) db.playlistSongs
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (playlistSongsRefs)
                    await $_getPrefetchedData<PlaylistRow, $PlaylistsTable,
                            PlaylistSongRow>(
                        currentTable: table,
                        referencedTable: $$PlaylistsTableReferences
                            ._playlistSongsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PlaylistsTableReferences(db, table, p0)
                                .playlistSongsRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.playlistId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$PlaylistsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PlaylistsTable,
    PlaylistRow,
    $$PlaylistsTableFilterComposer,
    $$PlaylistsTableOrderingComposer,
    $$PlaylistsTableAnnotationComposer,
    $$PlaylistsTableCreateCompanionBuilder,
    $$PlaylistsTableUpdateCompanionBuilder,
    (PlaylistRow, $$PlaylistsTableReferences),
    PlaylistRow,
    PrefetchHooks Function({bool playlistSongsRefs})>;
typedef $$PlaylistSongsTableCreateCompanionBuilder = PlaylistSongsCompanion
    Function({
  required String playlistId,
  required int position,
  required int songId,
  Value<int> rowid,
});
typedef $$PlaylistSongsTableUpdateCompanionBuilder = PlaylistSongsCompanion
    Function({
  Value<String> playlistId,
  Value<int> position,
  Value<int> songId,
  Value<int> rowid,
});

final class $$PlaylistSongsTableReferences extends BaseReferences<_$AppDatabase,
    $PlaylistSongsTable, PlaylistSongRow> {
  $$PlaylistSongsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $PlaylistsTable _playlistIdTable(_$AppDatabase db) =>
      db.playlists.createAlias('playlist_songs__playlist_id__playlists__id');

  $$PlaylistsTableProcessedTableManager get playlistId {
    final $_column = $_itemColumn<String>('playlist_id')!;

    final manager = $$PlaylistsTableTableManager($_db, $_db.playlists)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_playlistIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('playlist_songs__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager($_db, $_db.songs)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PlaylistSongsTableFilterComposer
    extends Composer<_$AppDatabase, $PlaylistSongsTable> {
  $$PlaylistSongsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
      column: $table.position, builder: (column) => ColumnFilters(column));

  $$PlaylistsTableFilterComposer get playlistId {
    final $$PlaylistsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.playlistId,
        referencedTable: $db.playlists,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaylistsTableFilterComposer(
              $db: $db,
              $table: $db.playlists,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.songId,
        referencedTable: $db.songs,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SongsTableFilterComposer(
              $db: $db,
              $table: $db.songs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PlaylistSongsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaylistSongsTable> {
  $$PlaylistSongsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
      column: $table.position, builder: (column) => ColumnOrderings(column));

  $$PlaylistsTableOrderingComposer get playlistId {
    final $$PlaylistsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.playlistId,
        referencedTable: $db.playlists,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaylistsTableOrderingComposer(
              $db: $db,
              $table: $db.playlists,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.songId,
        referencedTable: $db.songs,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SongsTableOrderingComposer(
              $db: $db,
              $table: $db.songs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PlaylistSongsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaylistSongsTable> {
  $$PlaylistSongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$PlaylistsTableAnnotationComposer get playlistId {
    final $$PlaylistsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.playlistId,
        referencedTable: $db.playlists,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PlaylistsTableAnnotationComposer(
              $db: $db,
              $table: $db.playlists,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.songId,
        referencedTable: $db.songs,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SongsTableAnnotationComposer(
              $db: $db,
              $table: $db.songs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PlaylistSongsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlaylistSongsTable,
    PlaylistSongRow,
    $$PlaylistSongsTableFilterComposer,
    $$PlaylistSongsTableOrderingComposer,
    $$PlaylistSongsTableAnnotationComposer,
    $$PlaylistSongsTableCreateCompanionBuilder,
    $$PlaylistSongsTableUpdateCompanionBuilder,
    (PlaylistSongRow, $$PlaylistSongsTableReferences),
    PlaylistSongRow,
    PrefetchHooks Function({bool playlistId, bool songId})> {
  $$PlaylistSongsTableTableManager(_$AppDatabase db, $PlaylistSongsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistSongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistSongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistSongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> playlistId = const Value.absent(),
            Value<int> position = const Value.absent(),
            Value<int> songId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PlaylistSongsCompanion(
            playlistId: playlistId,
            position: position,
            songId: songId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String playlistId,
            required int position,
            required int songId,
            Value<int> rowid = const Value.absent(),
          }) =>
              PlaylistSongsCompanion.insert(
            playlistId: playlistId,
            position: position,
            songId: songId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$PlaylistSongsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({playlistId = false, songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (playlistId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.playlistId,
                    referencedTable:
                        $$PlaylistSongsTableReferences._playlistIdTable(db),
                    referencedColumn:
                        $$PlaylistSongsTableReferences._playlistIdTable(db).id,
                  ) as T;
                }
                if (songId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.songId,
                    referencedTable:
                        $$PlaylistSongsTableReferences._songIdTable(db),
                    referencedColumn:
                        $$PlaylistSongsTableReferences._songIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$PlaylistSongsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PlaylistSongsTable,
    PlaylistSongRow,
    $$PlaylistSongsTableFilterComposer,
    $$PlaylistSongsTableOrderingComposer,
    $$PlaylistSongsTableAnnotationComposer,
    $$PlaylistSongsTableCreateCompanionBuilder,
    $$PlaylistSongsTableUpdateCompanionBuilder,
    (PlaylistSongRow, $$PlaylistSongsTableReferences),
    PlaylistSongRow,
    PrefetchHooks Function({bool playlistId, bool songId})>;
typedef $$PlaybackHistoryTableCreateCompanionBuilder = PlaybackHistoryCompanion
    Function({
  Value<int> id,
  required int songId,
  required int timestampUtcMs,
});
typedef $$PlaybackHistoryTableUpdateCompanionBuilder = PlaybackHistoryCompanion
    Function({
  Value<int> id,
  Value<int> songId,
  Value<int> timestampUtcMs,
});

final class $$PlaybackHistoryTableReferences extends BaseReferences<
    _$AppDatabase, $PlaybackHistoryTable, PlaybackHistoryRow> {
  $$PlaybackHistoryTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('playback_history__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager($_db, $_db.songs)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PlaybackHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $PlaybackHistoryTable> {
  $$PlaybackHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timestampUtcMs => $composableBuilder(
      column: $table.timestampUtcMs,
      builder: (column) => ColumnFilters(column));

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.songId,
        referencedTable: $db.songs,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SongsTableFilterComposer(
              $db: $db,
              $table: $db.songs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PlaybackHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaybackHistoryTable> {
  $$PlaybackHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timestampUtcMs => $composableBuilder(
      column: $table.timestampUtcMs,
      builder: (column) => ColumnOrderings(column));

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.songId,
        referencedTable: $db.songs,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SongsTableOrderingComposer(
              $db: $db,
              $table: $db.songs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PlaybackHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaybackHistoryTable> {
  $$PlaybackHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get timestampUtcMs => $composableBuilder(
      column: $table.timestampUtcMs, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.songId,
        referencedTable: $db.songs,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SongsTableAnnotationComposer(
              $db: $db,
              $table: $db.songs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PlaybackHistoryTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlaybackHistoryTable,
    PlaybackHistoryRow,
    $$PlaybackHistoryTableFilterComposer,
    $$PlaybackHistoryTableOrderingComposer,
    $$PlaybackHistoryTableAnnotationComposer,
    $$PlaybackHistoryTableCreateCompanionBuilder,
    $$PlaybackHistoryTableUpdateCompanionBuilder,
    (PlaybackHistoryRow, $$PlaybackHistoryTableReferences),
    PlaybackHistoryRow,
    PrefetchHooks Function({bool songId})> {
  $$PlaybackHistoryTableTableManager(
      _$AppDatabase db, $PlaybackHistoryTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> songId = const Value.absent(),
            Value<int> timestampUtcMs = const Value.absent(),
          }) =>
              PlaybackHistoryCompanion(
            id: id,
            songId: songId,
            timestampUtcMs: timestampUtcMs,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int songId,
            required int timestampUtcMs,
          }) =>
              PlaybackHistoryCompanion.insert(
            id: id,
            songId: songId,
            timestampUtcMs: timestampUtcMs,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$PlaybackHistoryTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (songId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.songId,
                    referencedTable:
                        $$PlaybackHistoryTableReferences._songIdTable(db),
                    referencedColumn:
                        $$PlaybackHistoryTableReferences._songIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$PlaybackHistoryTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PlaybackHistoryTable,
    PlaybackHistoryRow,
    $$PlaybackHistoryTableFilterComposer,
    $$PlaybackHistoryTableOrderingComposer,
    $$PlaybackHistoryTableAnnotationComposer,
    $$PlaybackHistoryTableCreateCompanionBuilder,
    $$PlaybackHistoryTableUpdateCompanionBuilder,
    (PlaybackHistoryRow, $$PlaybackHistoryTableReferences),
    PlaybackHistoryRow,
    PrefetchHooks Function({bool songId})>;
typedef $$ItemInteractionsTableCreateCompanionBuilder
    = ItemInteractionsCompanion Function({
  required String itemId,
  required String itemType,
  required int interaction,
  required int timestampUtcMs,
  Value<int> rowid,
});
typedef $$ItemInteractionsTableUpdateCompanionBuilder
    = ItemInteractionsCompanion Function({
  Value<String> itemId,
  Value<String> itemType,
  Value<int> interaction,
  Value<int> timestampUtcMs,
  Value<int> rowid,
});

class $$ItemInteractionsTableFilterComposer
    extends Composer<_$AppDatabase, $ItemInteractionsTable> {
  $$ItemInteractionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemType => $composableBuilder(
      column: $table.itemType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get interaction => $composableBuilder(
      column: $table.interaction, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timestampUtcMs => $composableBuilder(
      column: $table.timestampUtcMs,
      builder: (column) => ColumnFilters(column));
}

class $$ItemInteractionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ItemInteractionsTable> {
  $$ItemInteractionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemType => $composableBuilder(
      column: $table.itemType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get interaction => $composableBuilder(
      column: $table.interaction, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timestampUtcMs => $composableBuilder(
      column: $table.timestampUtcMs,
      builder: (column) => ColumnOrderings(column));
}

class $$ItemInteractionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ItemInteractionsTable> {
  $$ItemInteractionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<int> get interaction => $composableBuilder(
      column: $table.interaction, builder: (column) => column);

  GeneratedColumn<int> get timestampUtcMs => $composableBuilder(
      column: $table.timestampUtcMs, builder: (column) => column);
}

class $$ItemInteractionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ItemInteractionsTable,
    ItemInteractionRow,
    $$ItemInteractionsTableFilterComposer,
    $$ItemInteractionsTableOrderingComposer,
    $$ItemInteractionsTableAnnotationComposer,
    $$ItemInteractionsTableCreateCompanionBuilder,
    $$ItemInteractionsTableUpdateCompanionBuilder,
    (
      ItemInteractionRow,
      BaseReferences<_$AppDatabase, $ItemInteractionsTable, ItemInteractionRow>
    ),
    ItemInteractionRow,
    PrefetchHooks Function()> {
  $$ItemInteractionsTableTableManager(
      _$AppDatabase db, $ItemInteractionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ItemInteractionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ItemInteractionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ItemInteractionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> itemId = const Value.absent(),
            Value<String> itemType = const Value.absent(),
            Value<int> interaction = const Value.absent(),
            Value<int> timestampUtcMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ItemInteractionsCompanion(
            itemId: itemId,
            itemType: itemType,
            interaction: interaction,
            timestampUtcMs: timestampUtcMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String itemId,
            required String itemType,
            required int interaction,
            required int timestampUtcMs,
            Value<int> rowid = const Value.absent(),
          }) =>
              ItemInteractionsCompanion.insert(
            itemId: itemId,
            itemType: itemType,
            interaction: interaction,
            timestampUtcMs: timestampUtcMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ItemInteractionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ItemInteractionsTable,
    ItemInteractionRow,
    $$ItemInteractionsTableFilterComposer,
    $$ItemInteractionsTableOrderingComposer,
    $$ItemInteractionsTableAnnotationComposer,
    $$ItemInteractionsTableCreateCompanionBuilder,
    $$ItemInteractionsTableUpdateCompanionBuilder,
    (
      ItemInteractionRow,
      BaseReferences<_$AppDatabase, $ItemInteractionsTable, ItemInteractionRow>
    ),
    ItemInteractionRow,
    PrefetchHooks Function()>;
typedef $$AppPreferencesTableTableCreateCompanionBuilder
    = AppPreferencesTableCompanion Function({
  Value<int> id,
  Value<bool> isOnboardingCompleted,
  required PerformanceProfile performanceProfile,
  required AppThemeMode themeMode,
  Value<LyricsAlignment> lyricsAlignment,
  Value<LyricsFontSize> lyricsFontSize,
  Value<bool> lyricsBlurEnabled,
  Value<bool> lyricsHighlightWords,
  Value<bool> useSystemFont,
  Value<PlayLogThreshold> playLogThreshold,
  Value<int> playLogThresholdPercent,
  Value<int> playLogMaxCapMinutes,
  Value<int> playLogMaxCapSeconds,
  Value<bool> notificationShowLike,
  Value<bool> notificationShowDislike,
  Value<bool> notificationShowShuffle,
  Value<bool> notificationShowRepeat,
  Value<bool> notificationShowClose,
  Value<NotificationAction> notificationLeftAction,
  Value<NotificationAction> notificationRightAction,
  Value<bool> stopOnTaskRemoved,
  Value<bool> minimizeToTrayOnClose,
});
typedef $$AppPreferencesTableTableUpdateCompanionBuilder
    = AppPreferencesTableCompanion Function({
  Value<int> id,
  Value<bool> isOnboardingCompleted,
  Value<PerformanceProfile> performanceProfile,
  Value<AppThemeMode> themeMode,
  Value<LyricsAlignment> lyricsAlignment,
  Value<LyricsFontSize> lyricsFontSize,
  Value<bool> lyricsBlurEnabled,
  Value<bool> lyricsHighlightWords,
  Value<bool> useSystemFont,
  Value<PlayLogThreshold> playLogThreshold,
  Value<int> playLogThresholdPercent,
  Value<int> playLogMaxCapMinutes,
  Value<int> playLogMaxCapSeconds,
  Value<bool> notificationShowLike,
  Value<bool> notificationShowDislike,
  Value<bool> notificationShowShuffle,
  Value<bool> notificationShowRepeat,
  Value<bool> notificationShowClose,
  Value<NotificationAction> notificationLeftAction,
  Value<NotificationAction> notificationRightAction,
  Value<bool> stopOnTaskRemoved,
  Value<bool> minimizeToTrayOnClose,
});

class $$AppPreferencesTableTableFilterComposer
    extends Composer<_$AppDatabase, $AppPreferencesTableTable> {
  $$AppPreferencesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isOnboardingCompleted => $composableBuilder(
      column: $table.isOnboardingCompleted,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<PerformanceProfile, PerformanceProfile, String>
      get performanceProfile => $composableBuilder(
          column: $table.performanceProfile,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<AppThemeMode, AppThemeMode, String>
      get themeMode => $composableBuilder(
          column: $table.themeMode,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<LyricsAlignment, LyricsAlignment, String>
      get lyricsAlignment => $composableBuilder(
          column: $table.lyricsAlignment,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<LyricsFontSize, LyricsFontSize, String>
      get lyricsFontSize => $composableBuilder(
          column: $table.lyricsFontSize,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get lyricsBlurEnabled => $composableBuilder(
      column: $table.lyricsBlurEnabled,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get lyricsHighlightWords => $composableBuilder(
      column: $table.lyricsHighlightWords,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get useSystemFont => $composableBuilder(
      column: $table.useSystemFont, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<PlayLogThreshold, PlayLogThreshold, String>
      get playLogThreshold => $composableBuilder(
          column: $table.playLogThreshold,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get playLogThresholdPercent => $composableBuilder(
      column: $table.playLogThresholdPercent,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get playLogMaxCapMinutes => $composableBuilder(
      column: $table.playLogMaxCapMinutes,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get playLogMaxCapSeconds => $composableBuilder(
      column: $table.playLogMaxCapSeconds,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get notificationShowLike => $composableBuilder(
      column: $table.notificationShowLike,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get notificationShowDislike => $composableBuilder(
      column: $table.notificationShowDislike,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get notificationShowShuffle => $composableBuilder(
      column: $table.notificationShowShuffle,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get notificationShowRepeat => $composableBuilder(
      column: $table.notificationShowRepeat,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get notificationShowClose => $composableBuilder(
      column: $table.notificationShowClose,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<NotificationAction, NotificationAction, String>
      get notificationLeftAction => $composableBuilder(
          column: $table.notificationLeftAction,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<NotificationAction, NotificationAction, String>
      get notificationRightAction => $composableBuilder(
          column: $table.notificationRightAction,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get stopOnTaskRemoved => $composableBuilder(
      column: $table.stopOnTaskRemoved,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get minimizeToTrayOnClose => $composableBuilder(
      column: $table.minimizeToTrayOnClose,
      builder: (column) => ColumnFilters(column));
}

class $$AppPreferencesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AppPreferencesTableTable> {
  $$AppPreferencesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isOnboardingCompleted => $composableBuilder(
      column: $table.isOnboardingCompleted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get performanceProfile => $composableBuilder(
      column: $table.performanceProfile,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get themeMode => $composableBuilder(
      column: $table.themeMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lyricsAlignment => $composableBuilder(
      column: $table.lyricsAlignment,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lyricsFontSize => $composableBuilder(
      column: $table.lyricsFontSize,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get lyricsBlurEnabled => $composableBuilder(
      column: $table.lyricsBlurEnabled,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get lyricsHighlightWords => $composableBuilder(
      column: $table.lyricsHighlightWords,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get useSystemFont => $composableBuilder(
      column: $table.useSystemFont,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get playLogThreshold => $composableBuilder(
      column: $table.playLogThreshold,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get playLogThresholdPercent => $composableBuilder(
      column: $table.playLogThresholdPercent,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get playLogMaxCapMinutes => $composableBuilder(
      column: $table.playLogMaxCapMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get playLogMaxCapSeconds => $composableBuilder(
      column: $table.playLogMaxCapSeconds,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get notificationShowLike => $composableBuilder(
      column: $table.notificationShowLike,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get notificationShowDislike => $composableBuilder(
      column: $table.notificationShowDislike,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get notificationShowShuffle => $composableBuilder(
      column: $table.notificationShowShuffle,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get notificationShowRepeat => $composableBuilder(
      column: $table.notificationShowRepeat,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get notificationShowClose => $composableBuilder(
      column: $table.notificationShowClose,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notificationLeftAction => $composableBuilder(
      column: $table.notificationLeftAction,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notificationRightAction => $composableBuilder(
      column: $table.notificationRightAction,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get stopOnTaskRemoved => $composableBuilder(
      column: $table.stopOnTaskRemoved,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get minimizeToTrayOnClose => $composableBuilder(
      column: $table.minimizeToTrayOnClose,
      builder: (column) => ColumnOrderings(column));
}

class $$AppPreferencesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppPreferencesTableTable> {
  $$AppPreferencesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get isOnboardingCompleted => $composableBuilder(
      column: $table.isOnboardingCompleted, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PerformanceProfile, String>
      get performanceProfile => $composableBuilder(
          column: $table.performanceProfile, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AppThemeMode, String> get themeMode =>
      $composableBuilder(column: $table.themeMode, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LyricsAlignment, String>
      get lyricsAlignment => $composableBuilder(
          column: $table.lyricsAlignment, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LyricsFontSize, String> get lyricsFontSize =>
      $composableBuilder(
          column: $table.lyricsFontSize, builder: (column) => column);

  GeneratedColumn<bool> get lyricsBlurEnabled => $composableBuilder(
      column: $table.lyricsBlurEnabled, builder: (column) => column);

  GeneratedColumn<bool> get lyricsHighlightWords => $composableBuilder(
      column: $table.lyricsHighlightWords, builder: (column) => column);

  GeneratedColumn<bool> get useSystemFont => $composableBuilder(
      column: $table.useSystemFont, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlayLogThreshold, String>
      get playLogThreshold => $composableBuilder(
          column: $table.playLogThreshold, builder: (column) => column);

  GeneratedColumn<int> get playLogThresholdPercent => $composableBuilder(
      column: $table.playLogThresholdPercent, builder: (column) => column);

  GeneratedColumn<int> get playLogMaxCapMinutes => $composableBuilder(
      column: $table.playLogMaxCapMinutes, builder: (column) => column);

  GeneratedColumn<int> get playLogMaxCapSeconds => $composableBuilder(
      column: $table.playLogMaxCapSeconds, builder: (column) => column);

  GeneratedColumn<bool> get notificationShowLike => $composableBuilder(
      column: $table.notificationShowLike, builder: (column) => column);

  GeneratedColumn<bool> get notificationShowDislike => $composableBuilder(
      column: $table.notificationShowDislike, builder: (column) => column);

  GeneratedColumn<bool> get notificationShowShuffle => $composableBuilder(
      column: $table.notificationShowShuffle, builder: (column) => column);

  GeneratedColumn<bool> get notificationShowRepeat => $composableBuilder(
      column: $table.notificationShowRepeat, builder: (column) => column);

  GeneratedColumn<bool> get notificationShowClose => $composableBuilder(
      column: $table.notificationShowClose, builder: (column) => column);

  GeneratedColumnWithTypeConverter<NotificationAction, String>
      get notificationLeftAction => $composableBuilder(
          column: $table.notificationLeftAction, builder: (column) => column);

  GeneratedColumnWithTypeConverter<NotificationAction, String>
      get notificationRightAction => $composableBuilder(
          column: $table.notificationRightAction, builder: (column) => column);

  GeneratedColumn<bool> get stopOnTaskRemoved => $composableBuilder(
      column: $table.stopOnTaskRemoved, builder: (column) => column);

  GeneratedColumn<bool> get minimizeToTrayOnClose => $composableBuilder(
      column: $table.minimizeToTrayOnClose, builder: (column) => column);
}

class $$AppPreferencesTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AppPreferencesTableTable,
    AppPreferencesRow,
    $$AppPreferencesTableTableFilterComposer,
    $$AppPreferencesTableTableOrderingComposer,
    $$AppPreferencesTableTableAnnotationComposer,
    $$AppPreferencesTableTableCreateCompanionBuilder,
    $$AppPreferencesTableTableUpdateCompanionBuilder,
    (
      AppPreferencesRow,
      BaseReferences<_$AppDatabase, $AppPreferencesTableTable,
          AppPreferencesRow>
    ),
    AppPreferencesRow,
    PrefetchHooks Function()> {
  $$AppPreferencesTableTableTableManager(
      _$AppDatabase db, $AppPreferencesTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppPreferencesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppPreferencesTableTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppPreferencesTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<bool> isOnboardingCompleted = const Value.absent(),
            Value<PerformanceProfile> performanceProfile = const Value.absent(),
            Value<AppThemeMode> themeMode = const Value.absent(),
            Value<LyricsAlignment> lyricsAlignment = const Value.absent(),
            Value<LyricsFontSize> lyricsFontSize = const Value.absent(),
            Value<bool> lyricsBlurEnabled = const Value.absent(),
            Value<bool> lyricsHighlightWords = const Value.absent(),
            Value<bool> useSystemFont = const Value.absent(),
            Value<PlayLogThreshold> playLogThreshold = const Value.absent(),
            Value<int> playLogThresholdPercent = const Value.absent(),
            Value<int> playLogMaxCapMinutes = const Value.absent(),
            Value<int> playLogMaxCapSeconds = const Value.absent(),
            Value<bool> notificationShowLike = const Value.absent(),
            Value<bool> notificationShowDislike = const Value.absent(),
            Value<bool> notificationShowShuffle = const Value.absent(),
            Value<bool> notificationShowRepeat = const Value.absent(),
            Value<bool> notificationShowClose = const Value.absent(),
            Value<NotificationAction> notificationLeftAction =
                const Value.absent(),
            Value<NotificationAction> notificationRightAction =
                const Value.absent(),
            Value<bool> stopOnTaskRemoved = const Value.absent(),
            Value<bool> minimizeToTrayOnClose = const Value.absent(),
          }) =>
              AppPreferencesTableCompanion(
            id: id,
            isOnboardingCompleted: isOnboardingCompleted,
            performanceProfile: performanceProfile,
            themeMode: themeMode,
            lyricsAlignment: lyricsAlignment,
            lyricsFontSize: lyricsFontSize,
            lyricsBlurEnabled: lyricsBlurEnabled,
            lyricsHighlightWords: lyricsHighlightWords,
            useSystemFont: useSystemFont,
            playLogThreshold: playLogThreshold,
            playLogThresholdPercent: playLogThresholdPercent,
            playLogMaxCapMinutes: playLogMaxCapMinutes,
            playLogMaxCapSeconds: playLogMaxCapSeconds,
            notificationShowLike: notificationShowLike,
            notificationShowDislike: notificationShowDislike,
            notificationShowShuffle: notificationShowShuffle,
            notificationShowRepeat: notificationShowRepeat,
            notificationShowClose: notificationShowClose,
            notificationLeftAction: notificationLeftAction,
            notificationRightAction: notificationRightAction,
            stopOnTaskRemoved: stopOnTaskRemoved,
            minimizeToTrayOnClose: minimizeToTrayOnClose,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<bool> isOnboardingCompleted = const Value.absent(),
            required PerformanceProfile performanceProfile,
            required AppThemeMode themeMode,
            Value<LyricsAlignment> lyricsAlignment = const Value.absent(),
            Value<LyricsFontSize> lyricsFontSize = const Value.absent(),
            Value<bool> lyricsBlurEnabled = const Value.absent(),
            Value<bool> lyricsHighlightWords = const Value.absent(),
            Value<bool> useSystemFont = const Value.absent(),
            Value<PlayLogThreshold> playLogThreshold = const Value.absent(),
            Value<int> playLogThresholdPercent = const Value.absent(),
            Value<int> playLogMaxCapMinutes = const Value.absent(),
            Value<int> playLogMaxCapSeconds = const Value.absent(),
            Value<bool> notificationShowLike = const Value.absent(),
            Value<bool> notificationShowDislike = const Value.absent(),
            Value<bool> notificationShowShuffle = const Value.absent(),
            Value<bool> notificationShowRepeat = const Value.absent(),
            Value<bool> notificationShowClose = const Value.absent(),
            Value<NotificationAction> notificationLeftAction =
                const Value.absent(),
            Value<NotificationAction> notificationRightAction =
                const Value.absent(),
            Value<bool> stopOnTaskRemoved = const Value.absent(),
            Value<bool> minimizeToTrayOnClose = const Value.absent(),
          }) =>
              AppPreferencesTableCompanion.insert(
            id: id,
            isOnboardingCompleted: isOnboardingCompleted,
            performanceProfile: performanceProfile,
            themeMode: themeMode,
            lyricsAlignment: lyricsAlignment,
            lyricsFontSize: lyricsFontSize,
            lyricsBlurEnabled: lyricsBlurEnabled,
            lyricsHighlightWords: lyricsHighlightWords,
            useSystemFont: useSystemFont,
            playLogThreshold: playLogThreshold,
            playLogThresholdPercent: playLogThresholdPercent,
            playLogMaxCapMinutes: playLogMaxCapMinutes,
            playLogMaxCapSeconds: playLogMaxCapSeconds,
            notificationShowLike: notificationShowLike,
            notificationShowDislike: notificationShowDislike,
            notificationShowShuffle: notificationShowShuffle,
            notificationShowRepeat: notificationShowRepeat,
            notificationShowClose: notificationShowClose,
            notificationLeftAction: notificationLeftAction,
            notificationRightAction: notificationRightAction,
            stopOnTaskRemoved: stopOnTaskRemoved,
            minimizeToTrayOnClose: minimizeToTrayOnClose,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AppPreferencesTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AppPreferencesTableTable,
    AppPreferencesRow,
    $$AppPreferencesTableTableFilterComposer,
    $$AppPreferencesTableTableOrderingComposer,
    $$AppPreferencesTableTableAnnotationComposer,
    $$AppPreferencesTableTableCreateCompanionBuilder,
    $$AppPreferencesTableTableUpdateCompanionBuilder,
    (
      AppPreferencesRow,
      BaseReferences<_$AppDatabase, $AppPreferencesTableTable,
          AppPreferencesRow>
    ),
    AppPreferencesRow,
    PrefetchHooks Function()>;
typedef $$IndexedFoldersTableCreateCompanionBuilder = IndexedFoldersCompanion
    Function({
  required String path,
  required int dateAddedUtcMs,
  Value<int> rowid,
});
typedef $$IndexedFoldersTableUpdateCompanionBuilder = IndexedFoldersCompanion
    Function({
  Value<String> path,
  Value<int> dateAddedUtcMs,
  Value<int> rowid,
});

class $$IndexedFoldersTableFilterComposer
    extends Composer<_$AppDatabase, $IndexedFoldersTable> {
  $$IndexedFoldersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dateAddedUtcMs => $composableBuilder(
      column: $table.dateAddedUtcMs,
      builder: (column) => ColumnFilters(column));
}

class $$IndexedFoldersTableOrderingComposer
    extends Composer<_$AppDatabase, $IndexedFoldersTable> {
  $$IndexedFoldersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dateAddedUtcMs => $composableBuilder(
      column: $table.dateAddedUtcMs,
      builder: (column) => ColumnOrderings(column));
}

class $$IndexedFoldersTableAnnotationComposer
    extends Composer<_$AppDatabase, $IndexedFoldersTable> {
  $$IndexedFoldersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get dateAddedUtcMs => $composableBuilder(
      column: $table.dateAddedUtcMs, builder: (column) => column);
}

class $$IndexedFoldersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $IndexedFoldersTable,
    IndexedFolderRow,
    $$IndexedFoldersTableFilterComposer,
    $$IndexedFoldersTableOrderingComposer,
    $$IndexedFoldersTableAnnotationComposer,
    $$IndexedFoldersTableCreateCompanionBuilder,
    $$IndexedFoldersTableUpdateCompanionBuilder,
    (
      IndexedFolderRow,
      BaseReferences<_$AppDatabase, $IndexedFoldersTable, IndexedFolderRow>
    ),
    IndexedFolderRow,
    PrefetchHooks Function()> {
  $$IndexedFoldersTableTableManager(
      _$AppDatabase db, $IndexedFoldersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndexedFoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndexedFoldersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndexedFoldersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> path = const Value.absent(),
            Value<int> dateAddedUtcMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              IndexedFoldersCompanion(
            path: path,
            dateAddedUtcMs: dateAddedUtcMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String path,
            required int dateAddedUtcMs,
            Value<int> rowid = const Value.absent(),
          }) =>
              IndexedFoldersCompanion.insert(
            path: path,
            dateAddedUtcMs: dateAddedUtcMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$IndexedFoldersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $IndexedFoldersTable,
    IndexedFolderRow,
    $$IndexedFoldersTableFilterComposer,
    $$IndexedFoldersTableOrderingComposer,
    $$IndexedFoldersTableAnnotationComposer,
    $$IndexedFoldersTableCreateCompanionBuilder,
    $$IndexedFoldersTableUpdateCompanionBuilder,
    (
      IndexedFolderRow,
      BaseReferences<_$AppDatabase, $IndexedFoldersTable, IndexedFolderRow>
    ),
    IndexedFolderRow,
    PrefetchHooks Function()>;
typedef $$ExcludedFoldersTableCreateCompanionBuilder = ExcludedFoldersCompanion
    Function({
  required String path,
  required int dateAddedUtcMs,
  Value<int> rowid,
});
typedef $$ExcludedFoldersTableUpdateCompanionBuilder = ExcludedFoldersCompanion
    Function({
  Value<String> path,
  Value<int> dateAddedUtcMs,
  Value<int> rowid,
});

class $$ExcludedFoldersTableFilterComposer
    extends Composer<_$AppDatabase, $ExcludedFoldersTable> {
  $$ExcludedFoldersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dateAddedUtcMs => $composableBuilder(
      column: $table.dateAddedUtcMs,
      builder: (column) => ColumnFilters(column));
}

class $$ExcludedFoldersTableOrderingComposer
    extends Composer<_$AppDatabase, $ExcludedFoldersTable> {
  $$ExcludedFoldersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dateAddedUtcMs => $composableBuilder(
      column: $table.dateAddedUtcMs,
      builder: (column) => ColumnOrderings(column));
}

class $$ExcludedFoldersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExcludedFoldersTable> {
  $$ExcludedFoldersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get dateAddedUtcMs => $composableBuilder(
      column: $table.dateAddedUtcMs, builder: (column) => column);
}

class $$ExcludedFoldersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ExcludedFoldersTable,
    ExcludedFolderRow,
    $$ExcludedFoldersTableFilterComposer,
    $$ExcludedFoldersTableOrderingComposer,
    $$ExcludedFoldersTableAnnotationComposer,
    $$ExcludedFoldersTableCreateCompanionBuilder,
    $$ExcludedFoldersTableUpdateCompanionBuilder,
    (
      ExcludedFolderRow,
      BaseReferences<_$AppDatabase, $ExcludedFoldersTable, ExcludedFolderRow>
    ),
    ExcludedFolderRow,
    PrefetchHooks Function()> {
  $$ExcludedFoldersTableTableManager(
      _$AppDatabase db, $ExcludedFoldersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExcludedFoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExcludedFoldersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExcludedFoldersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> path = const Value.absent(),
            Value<int> dateAddedUtcMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ExcludedFoldersCompanion(
            path: path,
            dateAddedUtcMs: dateAddedUtcMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String path,
            required int dateAddedUtcMs,
            Value<int> rowid = const Value.absent(),
          }) =>
              ExcludedFoldersCompanion.insert(
            path: path,
            dateAddedUtcMs: dateAddedUtcMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ExcludedFoldersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ExcludedFoldersTable,
    ExcludedFolderRow,
    $$ExcludedFoldersTableFilterComposer,
    $$ExcludedFoldersTableOrderingComposer,
    $$ExcludedFoldersTableAnnotationComposer,
    $$ExcludedFoldersTableCreateCompanionBuilder,
    $$ExcludedFoldersTableUpdateCompanionBuilder,
    (
      ExcludedFolderRow,
      BaseReferences<_$AppDatabase, $ExcludedFoldersTable, ExcludedFolderRow>
    ),
    ExcludedFolderRow,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db, _db.songs);
  $$PlaybackQueuesTableTableManager get playbackQueues =>
      $$PlaybackQueuesTableTableManager(_db, _db.playbackQueues);
  $$QueueSongsTableTableManager get queueSongs =>
      $$QueueSongsTableTableManager(_db, _db.queueSongs);
  $$PlaybackSettingsTableTableTableManager get playbackSettingsTable =>
      $$PlaybackSettingsTableTableTableManager(_db, _db.playbackSettingsTable);
  $$ActiveSessionTableTableTableManager get activeSessionTable =>
      $$ActiveSessionTableTableTableManager(_db, _db.activeSessionTable);
  $$PlaylistsTableTableManager get playlists =>
      $$PlaylistsTableTableManager(_db, _db.playlists);
  $$PlaylistSongsTableTableManager get playlistSongs =>
      $$PlaylistSongsTableTableManager(_db, _db.playlistSongs);
  $$PlaybackHistoryTableTableManager get playbackHistory =>
      $$PlaybackHistoryTableTableManager(_db, _db.playbackHistory);
  $$ItemInteractionsTableTableManager get itemInteractions =>
      $$ItemInteractionsTableTableManager(_db, _db.itemInteractions);
  $$AppPreferencesTableTableTableManager get appPreferencesTable =>
      $$AppPreferencesTableTableTableManager(_db, _db.appPreferencesTable);
  $$IndexedFoldersTableTableManager get indexedFolders =>
      $$IndexedFoldersTableTableManager(_db, _db.indexedFolders);
  $$ExcludedFoldersTableTableManager get excludedFolders =>
      $$ExcludedFoldersTableTableManager(_db, _db.excludedFolders);
}
