import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/listening_stats.dart';
import '../../domain/entities/song.dart';
import 'listening_stats_providers.dart';

/// Data model for the For You screen.
class ForYouData {
  const ForYouData({
    required this.recentlyPlayed,
    required this.topTracks,
    required this.dailyMix,
    this.topTrackStats = const [],
  });

  final List<Song> recentlyPlayed;
  final List<Song> topTracks;
  final List<Song> dailyMix;
  final List<SongListeningStat> topTrackStats;

  bool get isEmpty =>
      recentlyPlayed.isEmpty && topTracks.isEmpty && dailyMix.isEmpty;
}

/// Controller for the For You screen.
class ForYouController extends AsyncNotifier<ForYouData> {
  @override
  Future<ForYouData> build() async {
    final useCase = ref.watch(getForYouFeedUseCaseProvider);
    final result = await useCase.call(null);
    final feed = result.when(ok: (v) => v, err: (e) => throw e);

    return ForYouData(
      recentlyPlayed: feed.recentlyPlayed,
      topTracks: feed.topTracks,
      dailyMix: feed.dailyMix,
      topTrackStats: feed.topTrackStats,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build());
  }
}

/// Provider for the For You controller.
final forYouControllerProvider =
    AsyncNotifierProvider<ForYouController, ForYouData>(
  ForYouController.new,
);
