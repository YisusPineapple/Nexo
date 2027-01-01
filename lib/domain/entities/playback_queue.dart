import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../value_objects/queue_id.dart';
import '../value_objects/song_id.dart';
import 'queue_source.dart';
import 'repeat_mode.dart';
import 'song.dart';

const int maxConcurrentQueues = 5;

/// Per-queue transition behavior overriding or inheriting global crossfade
/// settings.
enum QueueTransitionRule {
  inheritGlobal,
  gapless,
  crossfade,
}

final class PlaybackQueue {
  const PlaybackQueue._({
    required this.id,
    required this.songs,
    required this.currentIndex,
    required this.repeatMode,
    required this.source,
    required this.shuffleEnabled,
    required this.preShuffleOrder,
    required this.preShuffleCurrentIndex,
    required this.position,
    required this.name,
    required this.isLocked,
    required this.allowDuplicates,
    required this.albumStraightThrough,
    required this.autoplayEnabled,
    required this.transitionRule,
  });

  final QueueId id;
  final List<Song> songs;
  final int currentIndex;
  final RepeatMode repeatMode;
  final QueueSource source;
  final bool shuffleEnabled;
  final List<Song>? preShuffleOrder;
  final int? preShuffleCurrentIndex;
  final Duration position;

  /// Optional custom label shown in the queue tab strip.
  final String? name;

  /// When `true`, prevents closing, replacing, reordering, removing tracks,
  /// clearing, or shuffling this queue.
  final bool isLocked;

  /// When `false`, blocks adding tracks that already exist in [songs].
  final bool allowDuplicates;

  /// When `true`, preserves original album track order and blocks shuffle.
  final bool albumStraightThrough;

  /// When `true`, reaching the end under [RepeatMode.off] appends local
  /// recommendations instead of stopping immediately.
  final bool autoplayEnabled;

  /// Per-queue gapless/crossfade rule override.
  final QueueTransitionRule transitionRule;

  Song? get currentSong => (currentIndex >= 0 && currentIndex < songs.length)
      ? songs[currentIndex]
      : null;

  bool get isEmpty => songs.isEmpty;

  /// Number of redundant occurrences of tracks sharing the same [SongId].
  int get duplicateCount {
    final seen = <int>{};
    var duplicates = 0;
    for (final song in songs) {
      if (!seen.add(song.id.value)) {
        duplicates++;
      }
    }
    return duplicates;
  }

  static Result<PlaybackQueue, Failure> create({
    required QueueId id,
    required List<Song> songs,
    int currentIndex = 0,
    RepeatMode repeatMode = RepeatMode.off,
    required QueueSource source,
    Duration position = Duration.zero,
    String? name,
    bool isLocked = false,
    bool allowDuplicates = true,
    bool albumStraightThrough = false,
    bool autoplayEnabled = false,
    QueueTransitionRule transitionRule = QueueTransitionRule.inheritGlobal,
  }) {
    if (position.isNegative) {
      return Err(ValidationFailure(
        'position cannot be negative, got $position.',
      ));
    }
    if (songs.isNotEmpty &&
        (currentIndex < 0 || currentIndex >= songs.length)) {
      return Err(ValidationFailure(
        'currentIndex $currentIndex is out of bounds for a queue of '
        '${songs.length} songs.',
      ));
    }
    return Ok(PlaybackQueue._(
      id: id,
      songs: List.unmodifiable(songs),
      currentIndex: songs.isEmpty ? -1 : currentIndex,
      repeatMode: repeatMode,
      source: source,
      shuffleEnabled: false,
      preShuffleOrder: null,
      preShuffleCurrentIndex: null,
      position: position,
      name: _normalizeName(name),
      isLocked: isLocked,
      allowDuplicates: allowDuplicates,
      albumStraightThrough: albumStraightThrough,
      autoplayEnabled: autoplayEnabled,
      transitionRule: transitionRule,
    ));
  }

  static String? _normalizeName(String? raw) {
    if (raw == null) {
      return null;
    }
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  PlaybackQueue _copy({
    QueueId? id,
    List<Song>? songs,
    int? currentIndex,
    RepeatMode? repeatMode,
    QueueSource? source,
    bool? shuffleEnabled,
    List<Song>? preShuffleOrder,
    bool clearPreShuffleOrder = false,
    int? preShuffleCurrentIndex,
    bool clearPreShuffleCurrentIndex = false,
    Duration? position,
    String? name,
    bool clearName = false,
    bool? isLocked,
    bool? allowDuplicates,
    bool? albumStraightThrough,
    bool? autoplayEnabled,
    QueueTransitionRule? transitionRule,
  }) {
    return PlaybackQueue._(
      id: id ?? this.id,
      songs: songs ?? this.songs,
      currentIndex: currentIndex ?? this.currentIndex,
      repeatMode: repeatMode ?? this.repeatMode,
      source: source ?? this.source,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      preShuffleOrder: clearPreShuffleOrder
          ? null
          : (preShuffleOrder ?? this.preShuffleOrder),
      preShuffleCurrentIndex: clearPreShuffleCurrentIndex
          ? null
          : (preShuffleCurrentIndex ?? this.preShuffleCurrentIndex),
      position: position ?? this.position,
      name: clearName ? null : (name ?? this.name),
      isLocked: isLocked ?? this.isLocked,
      allowDuplicates: allowDuplicates ?? this.allowDuplicates,
      albumStraightThrough: albumStraightThrough ?? this.albumStraightThrough,
      autoplayEnabled: autoplayEnabled ?? this.autoplayEnabled,
      transitionRule: transitionRule ?? this.transitionRule,
    );
  }

  PlaybackQueue withId(QueueId newId) {
    if (newId == id) {
      return this;
    }
    return _copy(id: newId);
  }

  PlaybackQueue withName(String? newName) {
    final normalized = _normalizeName(newName);
    return _copy(
      name: normalized,
      clearName: normalized == null,
    );
  }

  PlaybackQueue withLocked(bool locked) {
    return _copy(isLocked: locked);
  }

  PlaybackQueue withAllowDuplicates(bool allow) {
    return _copy(allowDuplicates: allow);
  }

  PlaybackQueue withAlbumStraightThrough(bool straightThrough) {
    return _copy(albumStraightThrough: straightThrough);
  }

  PlaybackQueue withAutoplayEnabled(bool enabled) {
    return _copy(autoplayEnabled: enabled);
  }

  PlaybackQueue withTransitionRule(QueueTransitionRule rule) {
    return _copy(transitionRule: rule);
  }

  PlaybackQueue duplicateAs(QueueId newId, {required String copyName}) {
    return _copy(
      id: newId,
      name: _normalizeName(copyName),
      clearName: _normalizeName(copyName) == null,
      isLocked: false,
    );
  }

  PlaybackQueue withSongLyricOffset(SongId songId, int lyricOffsetMs) {
    final (updatedSongs, songsChanged) =
        _mapSongLyricOffset(songs, songId, lyricOffsetMs);
    var preChanged = false;
    List<Song>? updatedPreShuffle = preShuffleOrder;
    if (preShuffleOrder != null) {
      final (mappedPre, changed) =
          _mapSongLyricOffset(preShuffleOrder!, songId, lyricOffsetMs);
      preChanged = changed;
      if (changed) {
        updatedPreShuffle = List.unmodifiable(mappedPre);
      }
    }
    if (!songsChanged && !preChanged) {
      return this;
    }
    return _copy(
      songs: songsChanged ? List.unmodifiable(updatedSongs) : songs,
      preShuffleOrder: updatedPreShuffle,
    );
  }

  static (List<Song>, bool) _mapSongLyricOffset(
    List<Song> list,
    SongId songId,
    int lyricOffsetMs,
  ) {
    var changed = false;
    final out = <Song>[];
    for (final song in list) {
      if (song.id == songId && song.lyricOffsetMs != lyricOffsetMs) {
        changed = true;
        out.add(song.copyWith(lyricOffsetMs: lyricOffsetMs));
      } else {
        out.add(song);
      }
    }
    return (out, changed);
  }

  Result<PlaybackQueue, Failure> withPosition(Duration newPosition) {
    if (newPosition.isNegative) {
      return Err(ValidationFailure(
        'position cannot be negative, got $newPosition.',
      ));
    }
    return Ok(_copy(position: newPosition));
  }

  Result<PlaybackQueue, Failure> withSongMoved({
    required int oldIndex,
    required int newIndex,
  }) {
    if (isLocked) {
      return const Err(
        ValidationFailure('Queue is locked. Unlock it to reorder tracks.'),
      );
    }
    if (oldIndex < 0 || oldIndex >= songs.length) {
      return Err(ValidationFailure(
        'oldIndex $oldIndex is out of bounds for a queue of '
        '${songs.length} songs.',
      ));
    }
    if (newIndex < 0 || newIndex >= songs.length) {
      return Err(ValidationFailure(
        'newIndex $newIndex is out of bounds for a queue of '
        '${songs.length} songs.',
      ));
    }

    final reordered = List<Song>.of(songs);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    return Ok(_copy(
      songs: List.unmodifiable(reordered),
      currentIndex: _adjustIndexAfterMove(currentIndex, oldIndex, newIndex),
    ));
  }

  static int _adjustIndexAfterMove(
    int trackedIndex,
    int oldIndex,
    int newIndex,
  ) {
    if (trackedIndex == oldIndex) {
      return newIndex;
    }
    if (oldIndex < trackedIndex && trackedIndex <= newIndex) {
      return trackedIndex - 1;
    }
    if (newIndex <= trackedIndex && trackedIndex < oldIndex) {
      return trackedIndex + 1;
    }
    return trackedIndex;
  }

  Result<PlaybackQueue, Failure> withSongAddedNext(Song song) {
    if (!allowDuplicates && songs.any((s) => s.id == song.id)) {
      return const Err(
        ValidationFailure('This song is already in the queue.'),
      );
    }
    final newSongs = List<Song>.of(songs);
    final insertIndex = (currentIndex >= 0 && currentIndex < songs.length)
        ? currentIndex + 1
        : songs.length;
    newSongs.insert(insertIndex, song);

    List<Song>? newPreShuffle;
    if (shuffleEnabled && preShuffleOrder != null) {
      newPreShuffle = List<Song>.of(preShuffleOrder!);
      final preIndex = (preShuffleCurrentIndex != null &&
              preShuffleCurrentIndex! >= 0 &&
              preShuffleCurrentIndex! < preShuffleOrder!.length)
          ? preShuffleCurrentIndex! + 1
          : preShuffleOrder!.length;
      newPreShuffle.insert(preIndex, song);
    }

    return Ok(_copy(
      songs: List.unmodifiable(newSongs),
      currentIndex: currentIndex < 0 ? 0 : currentIndex,
      preShuffleOrder:
          newPreShuffle != null ? List.unmodifiable(newPreShuffle) : null,
      clearPreShuffleOrder: newPreShuffle == null,
    ));
  }

  Result<PlaybackQueue, Failure> withSongAddedLast(Song song) {
    if (!allowDuplicates && songs.any((s) => s.id == song.id)) {
      return const Err(
        ValidationFailure('This song is already in the queue.'),
      );
    }
    final newSongs = List<Song>.of(songs)..add(song);

    List<Song>? newPreShuffle;
    if (shuffleEnabled && preShuffleOrder != null) {
      newPreShuffle = List<Song>.of(preShuffleOrder!)..add(song);
    }

    return Ok(_copy(
      songs: List.unmodifiable(newSongs),
      currentIndex: currentIndex < 0 ? 0 : currentIndex,
      preShuffleOrder:
          newPreShuffle != null ? List.unmodifiable(newPreShuffle) : null,
      clearPreShuffleOrder: newPreShuffle == null,
    ));
  }

  Result<PlaybackQueue, Failure> withSongInsertedAt(int index, Song song) {
    if (isLocked) {
      return const Err(
        ValidationFailure('Queue is locked. Unlock it to modify tracks.'),
      );
    }
    final clamped = index.clamp(0, songs.length);
    final newSongs = List<Song>.of(songs)..insert(clamped, song);
    var nextCurrent = currentIndex;
    if (currentIndex < 0) {
      nextCurrent = 0;
    } else if (clamped <= currentIndex) {
      nextCurrent = currentIndex + 1;
    }

    List<Song>? newPreShuffle;
    if (shuffleEnabled && preShuffleOrder != null) {
      newPreShuffle = List<Song>.of(preShuffleOrder!)..add(song);
    }

    return Ok(_copy(
      songs: List.unmodifiable(newSongs),
      currentIndex: nextCurrent,
      preShuffleOrder:
          newPreShuffle != null ? List.unmodifiable(newPreShuffle) : null,
      clearPreShuffleOrder: newPreShuffle == null,
    ));
  }

  Result<PlaybackQueue, Failure> withSongRemovedAt(int index) {
    if (isLocked) {
      return const Err(
        ValidationFailure('Queue is locked. Unlock it to remove tracks.'),
      );
    }
    if (index < 0 || index >= songs.length) {
      return Err(ValidationFailure(
        'index $index is out of bounds for a queue of ${songs.length} songs.',
      ));
    }

    final newSongs = List<Song>.of(songs);
    final removed = newSongs.removeAt(index);

    var nextCurrent = currentIndex;
    var nextPosition = position;
    if (newSongs.isEmpty) {
      nextCurrent = -1;
      nextPosition = Duration.zero;
    } else if (index < currentIndex) {
      nextCurrent = currentIndex - 1;
    } else if (index == currentIndex) {
      nextCurrent = index >= newSongs.length ? newSongs.length - 1 : index;
      nextPosition = Duration.zero;
    }

    List<Song>? newPreShuffle;
    int? newPreCurrent = preShuffleCurrentIndex;
    if (shuffleEnabled && preShuffleOrder != null) {
      newPreShuffle = List<Song>.of(preShuffleOrder!);
      final removePos = newPreShuffle.indexWhere((s) => s.id == removed.id);
      if (removePos >= 0) {
        newPreShuffle.removeAt(removePos);
        if (newPreCurrent != null) {
          if (newPreShuffle.isEmpty) {
            newPreCurrent = -1;
          } else if (removePos < newPreCurrent) {
            newPreCurrent = newPreCurrent - 1;
          } else if (removePos == newPreCurrent &&
              newPreCurrent >= newPreShuffle.length) {
            newPreCurrent = newPreShuffle.length - 1;
          }
        }
      }
    }

    return Ok(_copy(
      songs: List.unmodifiable(newSongs),
      currentIndex: nextCurrent,
      position: nextPosition,
      shuffleEnabled: newSongs.isEmpty ? false : shuffleEnabled,
      preShuffleOrder: newSongs.isEmpty
          ? null
          : (newPreShuffle != null ? List.unmodifiable(newPreShuffle) : null),
      clearPreShuffleOrder: newSongs.isEmpty || newPreShuffle == null,
      preShuffleCurrentIndex: newSongs.isEmpty ? null : newPreCurrent,
      clearPreShuffleCurrentIndex: newSongs.isEmpty,
    ));
  }

  Result<PlaybackQueue, Failure> withCleared() {
    if (isLocked) {
      return const Err(
        ValidationFailure('Queue is locked. Unlock it to clear tracks.'),
      );
    }
    return Ok(_copy(
      songs: const [],
      currentIndex: -1,
      shuffleEnabled: false,
      clearPreShuffleOrder: true,
      clearPreShuffleCurrentIndex: true,
      position: Duration.zero,
    ));
  }

  Result<PlaybackQueue, Failure> withDuplicatesRemoved() {
    if (isLocked) {
      return const Err(
        ValidationFailure('Queue is locked. Unlock it to remove duplicates.'),
      );
    }
    if (duplicateCount == 0) {
      return Ok(this);
    }

    // Keep the currently playing occurrence if duplicated, otherwise keep the
    // earliest occurrence in the queue.
    final activeSongId = currentSong?.id.value;
    final seen = <int>{};
    final deduped = <Song>[];
    var newCurrentIndex = -1;

    for (var i = 0; i < songs.length; i++) {
      final song = songs[i];
      final idVal = song.id.value;
      if (i == currentIndex) {
        if (seen.contains(idVal)) {
          // Drop earlier occurrence in favor of the actively playing one.
          final existingIdx = deduped.indexWhere((s) => s.id.value == idVal);
          if (existingIdx >= 0) {
            deduped.removeAt(existingIdx);
          }
        }
        seen.add(idVal);
        newCurrentIndex = deduped.length;
        deduped.add(song);
        continue;
      }
      if (activeSongId != null &&
          idVal == activeSongId &&
          !seen.contains(idVal)) {
        // Skip pre-current duplicate so the active occurrence stays anchored.
        continue;
      }
      if (seen.add(idVal)) {
        deduped.add(song);
      }
    }

    List<Song>? newPreShuffle;
    int? newPreCurrent = preShuffleCurrentIndex;
    if (shuffleEnabled && preShuffleOrder != null) {
      final preSeen = <int>{};
      final preDeduped = <Song>[];
      final preActiveId = (preShuffleCurrentIndex != null &&
              preShuffleCurrentIndex! >= 0 &&
              preShuffleCurrentIndex! < preShuffleOrder!.length)
          ? preShuffleOrder![preShuffleCurrentIndex!].id.value
          : null;
      newPreCurrent = -1;
      for (var i = 0; i < preShuffleOrder!.length; i++) {
        final song = preShuffleOrder![i];
        final idVal = song.id.value;
        if (i == preShuffleCurrentIndex) {
          preSeen.add(idVal);
          newPreCurrent = preDeduped.length;
          preDeduped.add(song);
          continue;
        }
        if (preActiveId != null &&
            idVal == preActiveId &&
            !preSeen.contains(idVal)) {
          continue;
        }
        if (preSeen.add(idVal)) {
          preDeduped.add(song);
        }
      }
      newPreShuffle = List.unmodifiable(preDeduped);
    }

    return Ok(_copy(
      songs: List.unmodifiable(deduped),
      currentIndex: currentIndex < 0 ? -1 : newCurrentIndex,
      preShuffleOrder: newPreShuffle,
      clearPreShuffleOrder: newPreShuffle == null,
      preShuffleCurrentIndex: newPreShuffle == null ? null : newPreCurrent,
      clearPreShuffleCurrentIndex: newPreShuffle == null,
    ));
  }

  Result<PlaybackQueue, Failure> withAppendedSongs(
    List<Song> extraSongs, {
    int? newCurrentIndex,
  }) {
    if (extraSongs.isEmpty) {
      return Ok(this);
    }
    final existingIds = songs.map((s) => s.id.value).toSet();
    final toAppend = <Song>[];
    for (final song in extraSongs) {
      if (!allowDuplicates && !existingIds.add(song.id.value)) {
        continue;
      }
      toAppend.add(song);
    }
    if (toAppend.isEmpty) {
      return Ok(this);
    }

    final newSongs = List<Song>.of(songs)..addAll(toAppend);
    List<Song>? newPreShuffle;
    if (shuffleEnabled && preShuffleOrder != null) {
      newPreShuffle = List<Song>.of(preShuffleOrder!)..addAll(toAppend);
    }

    final targetIndex = newCurrentIndex ?? currentIndex;
    if (targetIndex != -1 &&
        (targetIndex < 0 || targetIndex >= newSongs.length)) {
      return Err(ValidationFailure(
        'newCurrentIndex $targetIndex is out of bounds for ${newSongs.length} songs.',
      ));
    }

    return Ok(_copy(
      songs: List.unmodifiable(newSongs),
      currentIndex: targetIndex,
      position: newCurrentIndex != null ? Duration.zero : position,
      preShuffleOrder:
          newPreShuffle != null ? List.unmodifiable(newPreShuffle) : null,
      clearPreShuffleOrder: newPreShuffle == null,
    ));
  }

  Result<PlaybackQueue, Failure> withShuffleEnabled({
    required List<Song> shuffled,
    required int newCurrentIndex,
  }) {
    if (shuffleEnabled) {
      return Ok(this);
    }
    if (isLocked) {
      return const Err(
        ValidationFailure('Queue is locked. Unlock it to shuffle.'),
      );
    }
    if (albumStraightThrough) {
      return const Err(
        ValidationFailure(
          'Disable album straight-through to shuffle this queue.',
        ),
      );
    }
    if (shuffled.length != songs.length) {
      return Err(ValidationFailure(
        'Shuffled list must contain the same ${songs.length} songs, '
        'got ${shuffled.length}.',
      ));
    }
    if (shuffled.isNotEmpty &&
        newCurrentIndex != -1 &&
        (newCurrentIndex < 0 || newCurrentIndex >= shuffled.length)) {
      return Err(ValidationFailure(
        'newCurrentIndex $newCurrentIndex is out of bounds for a '
        'shuffled queue of ${shuffled.length} songs.',
      ));
    }
    return Ok(_copy(
      songs: List.unmodifiable(shuffled),
      currentIndex: shuffled.isEmpty ? -1 : newCurrentIndex,
      shuffleEnabled: true,
      preShuffleOrder: songs,
      preShuffleCurrentIndex: currentIndex,
    ));
  }

  PlaybackQueue withShuffleDisabled() {
    if (!shuffleEnabled || preShuffleOrder == null) {
      return this;
    }
    return _copy(
      songs: preShuffleOrder!,
      currentIndex: preShuffleCurrentIndex ?? -1,
      shuffleEnabled: false,
      clearPreShuffleOrder: true,
      clearPreShuffleCurrentIndex: true,
    );
  }

  PlaybackQueue withRepeatMode(RepeatMode mode) {
    return _copy(repeatMode: mode);
  }

  Result<PlaybackQueue, Failure> withCurrentIndex(int index) {
    if (songs.isEmpty) {
      return const Err(
        ValidationFailure('Cannot set currentIndex on an empty queue.'),
      );
    }
    if (index < 0 || index >= songs.length) {
      return Err(ValidationFailure(
        'currentIndex $index is out of bounds for a queue of '
        '${songs.length} songs.',
      ));
    }
    return Ok(_copy(
      currentIndex: index,
      position: Duration.zero,
    ));
  }

  Result<PlaybackQueue, Failure> withAdvancedToNext() {
    if (songs.isEmpty) {
      return const Err(ValidationFailure('Cannot advance an empty queue.'));
    }
    if (repeatMode == RepeatMode.one) {
      return Ok(this);
    }
    if (currentIndex < 0) {
      return withCurrentIndex(0);
    }
    final isLastSong = currentIndex == songs.length - 1;
    if (!isLastSong) {
      return withCurrentIndex(currentIndex + 1);
    }
    if (repeatMode == RepeatMode.all) {
      return withCurrentIndex(0);
    }
    return Ok(_copy(
      currentIndex: -1,
      position: Duration.zero,
    ));
  }

  Result<PlaybackQueue, Failure> withAdvancedToPrevious() {
    if (songs.isEmpty) {
      return const Err(ValidationFailure('Cannot advance an empty queue.'));
    }
    if (repeatMode == RepeatMode.one) {
      return Ok(this);
    }
    if (currentIndex < 0) {
      return withCurrentIndex(songs.length - 1);
    }
    final isFirstSong = currentIndex == 0;
    if (!isFirstSong) {
      return withCurrentIndex(currentIndex - 1);
    }
    if (repeatMode == RepeatMode.all) {
      return withCurrentIndex(songs.length - 1);
    }
    return withCurrentIndex(0);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is PlaybackQueue && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
