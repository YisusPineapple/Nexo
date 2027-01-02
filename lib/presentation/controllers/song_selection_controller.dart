import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/song.dart';

/// Lightweight per-screen multi-selection controller supporting:
/// - Android / touch long-press to enter selection mode and toggle rows.
/// - Desktop `Ctrl`/`Cmd + click` to toggle individual rows.
/// - Desktop `Shift + click` for inclusive range selection from the last anchor.
///
/// Uses an insertion-ordered map keyed by `SongId.value` so batch queue and
/// playlist actions preserve selection order while keeping lookups O(1).
class SongSelectionController extends ChangeNotifier {
  final LinkedHashMap<int, Song> _selectedById = LinkedHashMap<int, Song>();
  int? _anchorIndex;

  bool get isActive => _selectedById.isNotEmpty;

  int get count => _selectedById.length;

  int? get anchorIndex => _anchorIndex;

  bool isSelected(int songId) => _selectedById.containsKey(songId);

  List<Song> get selectedSongs => List<Song>.unmodifiable(_selectedById.values);

  List<int> get selectedSongIds => List<int>.unmodifiable(_selectedById.keys);

  /// Enters selection mode (or toggles [song]) on long-press.
  void handleLongPress(Song song, int index) {
    final id = song.id.value;
    if (_selectedById.containsKey(id)) {
      _selectedById.remove(id);
    } else {
      _selectedById[id] = song;
    }
    _anchorIndex = _selectedById.isEmpty ? null : index;
    notifyListeners();
  }

  /// Handles a tap on [song] at [index].
  ///
  /// Returns `true` when the tap was consumed by selection mode (`Shift`,
  /// `Ctrl`/`Cmd`, or already active selection), or `false` when the caller
  /// should perform its normal playback action.
  bool handleTap(
    Song song,
    int index, {
    required Song? Function(int i) songAt,
    required int totalCount,
    bool? isControlDown,
    bool? isShiftDown,
  }) {
    final ctrl = isControlDown ??
        (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed);
    final shift = isShiftDown ?? HardwareKeyboard.instance.isShiftPressed;

    if (shift && _anchorIndex != null) {
      final start = math.min(_anchorIndex!, index).clamp(0, totalCount - 1);
      final end = math.max(_anchorIndex!, index).clamp(0, totalCount - 1);
      for (var i = start; i <= end; i++) {
        final item = songAt(i);
        if (item != null) {
          _selectedById[item.id.value] = item;
        }
      }
      _anchorIndex = index;
      notifyListeners();
      return true;
    }

    if (ctrl || isActive) {
      final id = song.id.value;
      if (_selectedById.containsKey(id)) {
        _selectedById.remove(id);
      } else {
        _selectedById[id] = song;
      }
      _anchorIndex = _selectedById.isEmpty ? null : index;
      notifyListeners();
      return true;
    }

    return false;
  }

  /// Adds all provided [songs] to the selection without clearing unrelated
  /// selections unless [replace] is true.
  void selectAll(Iterable<Song> songs, {bool replace = true}) {
    if (replace) {
      _selectedById.clear();
    }
    var countAdded = 0;
    for (final song in songs) {
      _selectedById[song.id.value] = song;
      countAdded++;
    }
    if (countAdded > 0 && _anchorIndex == null) {
      _anchorIndex = 0;
    }
    notifyListeners();
  }

  /// Exits selection mode and clears all selected songs.
  void clear() {
    if (_selectedById.isEmpty && _anchorIndex == null) {
      return;
    }
    _selectedById.clear();
    _anchorIndex = null;
    notifyListeners();
  }
}
