import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/failures.dart';
import '../providers/playlist_providers.dart';

class AddToPlaylistDialog extends ConsumerWidget {
  const AddToPlaylistDialog({
    super.key,
    this.songId,
    this.songIds,
  }) : assert(
          songId != null || (songIds != null && songIds.length > 0),
          'Provide either songId or non-empty songIds.',
        );

  /// Single stable SQLite-assigned SongId integer (schema 15+).
  final int? songId;

  /// Optional batch list of stable SongId integers for multi-selection.
  final List<int>? songIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.watch(playlistsProvider);
    final batchIds = songIds;
    final isBatch = batchIds != null && batchIds.length > 1;

    return AlertDialog(
      title: Text(
        isBatch
            ? 'Add ${batchIds.length} Songs to Playlist'
            : 'Add to Playlist',
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: playlistsAsync.when(
          data: (playlists) {
            if (playlists.isEmpty) {
              return const Text('No playlists available. Create one first.');
            }
            return ListView.builder(
              shrinkWrap: true,
              itemCount: playlists.length,
              itemBuilder: (context, index) {
                final playlist = playlists[index];
                return ListTile(
                  title: Text(playlist.name),
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    final controller = ref.read(playlistControllerProvider);

                    String message;
                    if (batchIds != null && batchIds.isNotEmpty) {
                      final res = await controller.addSongs(
                        playlist.id.value,
                        batchIds,
                      );
                      if (res.error != null) {
                        message = res.error!;
                      } else {
                        final label =
                            res.added == 1 ? '1 song' : '${res.added} songs';
                        message = 'Added $label to ${playlist.name}';
                      }
                    } else {
                      final error = await controller.addSong(
                        playlist.id.value,
                        songId!,
                      );
                      message = error ?? 'Added to ${playlist.name}';
                    }

                    if (context.mounted) {
                      navigator.pop();
                    }
                    messenger.showSnackBar(SnackBar(content: Text(message)));
                  },
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) {
            final msg = e is Failure ? e.message : e.toString();
            return Text('Error: $msg');
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
