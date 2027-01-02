import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:nexo/presentation/controllers/song_selection_controller.dart';

Song _song(int id) {
  return Song.create(
    id: SongId(id),
    title: 'Title $id',
    trackArtistId: const ArtistId('Artist'),
    duration: const Duration(minutes: 3),
    filePath: '/music/$id.mp3',
    format: AudioFormat.mp3,
    fileSizeBytes: 1000,
    dateAddedUtc: DateTime.utc(2026, 1, 1),
  ).valueOrNull!;
}

void main() {
  group('SongSelectionController', () {
    late SongSelectionController controller;
    late List<Song> catalog;

    setUp(() {
      controller = SongSelectionController();
      catalog = List.generate(6, (i) => _song(i + 1));
    });

    tearDown(() {
      controller.dispose();
    });

    test('normal tap when inactive is not consumed', () {
      final consumed = controller.handleTap(
        catalog[0],
        0,
        songAt: (i) => catalog[i],
        totalCount: catalog.length,
        isControlDown: false,
        isShiftDown: false,
      );

      expect(consumed, isFalse);
      expect(controller.isActive, isFalse);
      expect(controller.count, 0);
    });

    test('long-press enters selection mode and toggles rows', () {
      controller.handleLongPress(catalog[1], 1);

      expect(controller.isActive, isTrue);
      expect(controller.count, 1);
      expect(controller.isSelected(2), isTrue);
      expect(controller.anchorIndex, 1);

      // Tap while active toggles another song without modifiers.
      final consumed = controller.handleTap(
        catalog[3],
        3,
        songAt: (i) => catalog[i],
        totalCount: catalog.length,
        isControlDown: false,
        isShiftDown: false,
      );
      expect(consumed, isTrue);
      expect(controller.selectedSongIds, [2, 4]);

      // Long-press on already selected item removes it.
      controller.handleLongPress(catalog[1], 1);
      expect(controller.selectedSongIds, [4]);
    });

    test('Ctrl+click enters selection mode and toggles individual tracks', () {
      final consumed1 = controller.handleTap(
        catalog[0],
        0,
        songAt: (i) => catalog[i],
        totalCount: catalog.length,
        isControlDown: true,
        isShiftDown: false,
      );
      expect(consumed1, isTrue);
      expect(controller.selectedSongIds, [1]);

      controller.handleTap(
        catalog[4],
        4,
        songAt: (i) => catalog[i],
        totalCount: catalog.length,
        isControlDown: true,
        isShiftDown: false,
      );
      expect(controller.selectedSongIds, [1, 5]);

      // Deselect first via Ctrl+click.
      controller.handleTap(
        catalog[0],
        0,
        songAt: (i) => catalog[i],
        totalCount: catalog.length,
        isControlDown: true,
        isShiftDown: false,
      );
      expect(controller.selectedSongIds, [5]);
    });

    test(
        'Shift+click selects inclusive forward/backward range and skips '
        'unloaded null slots', () {
      controller.handleLongPress(catalog[1], 1); // anchor = 1

      // Forward range 1..4 with index 3 unloaded (null).
      final consumedForward = controller.handleTap(
        catalog[4],
        4,
        songAt: (i) => i == 3 ? null : catalog[i],
        totalCount: catalog.length,
        isControlDown: false,
        isShiftDown: true,
      );

      expect(consumedForward, isTrue);
      expect(controller.selectedSongIds, [2, 3, 5]);
      expect(controller.anchorIndex, 4);

      // Backward range 4..2.
      controller.clear();
      controller.handleLongPress(catalog[4], 4); // anchor = 4
      controller.handleTap(
        catalog[2],
        2,
        songAt: (i) => catalog[i],
        totalCount: catalog.length,
        isControlDown: false,
        isShiftDown: true,
      );
      expect(controller.selectedSongIds, [5, 3, 4]);
    });

    test('selectAll and clear update state cleanly', () {
      controller.selectAll(catalog.take(3));
      expect(controller.count, 3);
      expect(controller.selectedSongIds, [1, 2, 3]);

      controller.clear();
      expect(controller.isActive, isFalse);
      expect(controller.count, 0);
      expect(controller.anchorIndex, isNull);
    });
  });
}
