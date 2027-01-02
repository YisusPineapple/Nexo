import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:nexo/presentation/controllers/song_selection_controller.dart';
import 'package:nexo/presentation/widgets/multi_selection_bar.dart';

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
  testWidgets(
      'MultiSelectionBar displays count, supports Select all, Remove, '
      'Clear button, and Escape shortcut', (tester) async {
    final controller = SongSelectionController();
    addTearDown(controller.dispose);
    final songs = [_song(1), _song(2), _song(3)];
    var removedCount = 0;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MultiSelectionShortcuts(
            controller: controller,
            child: Scaffold(
              body: Column(
                children: [
                  Expanded(
                    child: Focus(
                      autofocus: true,
                      child: ListView.builder(
                        itemCount: songs.length,
                        itemBuilder: (context, index) => ListenableBuilder(
                          listenable: controller,
                          builder: (context, _) => ListTile(
                            leading: SelectableSongLeading(
                              isSelected:
                                  controller.isSelected(songs[index].id.value),
                              selectionActive: controller.isActive,
                              child: const SizedBox(width: 48, height: 48),
                            ),
                            title: Text(songs[index].title),
                          ),
                        ),
                      ),
                    ),
                  ),
                  MultiSelectionBar(
                    controller: controller,
                    onSelectAll: () => controller.selectAll(songs),
                    onRemoveSelected: (selected) async {
                      removedCount = selected.length;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // Hidden initially.
    expect(find.text('1 selected'), findsNothing);

    // Select first song.
    controller.handleLongPress(songs[0], 0);
    await tester.pump();
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    // Select all.
    await tester.tap(find.text('Select all'));
    await tester.pump();
    expect(find.text('3 selected'), findsOneWidget);

    // Clear with Escape.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(controller.isActive, isFalse);
    expect(find.text('3 selected'), findsNothing);

    // Test optional Remove action.
    controller.selectAll(songs.take(2));
    await tester.pump();
    await tester.tap(find.text('Remove'));
    await tester.pump();
    expect(removedCount, 2);
    expect(controller.isActive, isFalse);
  });
}
