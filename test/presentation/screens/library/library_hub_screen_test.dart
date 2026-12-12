import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/presentation/providers/library_providers.dart';
import 'package:nexo/presentation/providers/playlist_providers.dart';
import 'package:nexo/presentation/providers/repository_providers.dart';
import 'package:nexo/presentation/screens/library/library_hub_screen.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../domain/repositories/fakes/fake_song_repository.dart';

Future<ProviderContainer> _pumpLibraryHub(
  WidgetTester tester,
  FakeSongRepository fakeRepo,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        songRepositoryProvider.overrideWithValue(fakeRepo),
        playlistsProvider.overrideWith((ref) async => const []),
      ],
      child: const MaterialApp(
        home: LibraryHubScreen(),
      ),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LibraryHubScreen)),
  );
  await container.read(indexDirectoriesControllerProvider.future);
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('LibraryHubScreen indexing error feedback (N1)', () {
    testWidgets('shows no error banner when idle', (tester) async {
      final fakeRepo = FakeSongRepository();
      await _pumpLibraryHub(tester, fakeRepo);

      expect(find.textContaining('Library scan failed'), findsNothing);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets(
        'displays AsyncError banner with failure message when refresh fails',
        (tester) async {
      final fakeRepo = FakeSongRepository()..failIndexing = true;
      final container = await _pumpLibraryHub(tester, fakeRepo);

      await container
          .read(indexDirectoriesControllerProvider.notifier)
          .refreshLibrary();
      await tester.pumpAndSettle();

      expect(
        find.text('Library scan failed: Fake refresh failure.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byTooltip('Dismiss'), findsOneWidget);

      final manageButton = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, PhosphorIconsRegular.folderPlus),
      );
      expect(manageButton.onPressed, isNotNull);
    });

    testWidgets('tapping Dismiss clears the error banner', (tester) async {
      final fakeRepo = FakeSongRepository()..failIndexing = true;
      final container = await _pumpLibraryHub(tester, fakeRepo);

      await container
          .read(indexDirectoriesControllerProvider.notifier)
          .refreshLibrary();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Dismiss'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Library scan failed'), findsNothing);
      expect(
        container.read(indexDirectoriesControllerProvider).hasError,
        isFalse,
      );
    });

    testWidgets(
        'tapping Retry re-runs failed indexDirectory and clears banner on '
        'success', (tester) async {
      final fakeRepo = FakeSongRepository()..failIndexing = true;
      final container = await _pumpLibraryHub(tester, fakeRepo);

      await container
          .read(indexDirectoriesControllerProvider.notifier)
          .indexDirectory('/music/test');
      await tester.pumpAndSettle();

      expect(
        find.text('Library scan failed: Fake indexing failure.'),
        findsOneWidget,
      );
      expect(fakeRepo.indexDirectoriesCallCount, 1);

      fakeRepo.failIndexing = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(fakeRepo.indexDirectoriesCallCount, 2);
      expect(find.textContaining('Library scan failed'), findsNothing);
      expect(
        container.read(indexDirectoriesControllerProvider).hasError,
        isFalse,
      );
    });
  });
}
