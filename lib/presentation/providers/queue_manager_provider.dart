import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/queue_summary.dart';
import '../../domain/usecases/multi_queue_usecases.dart';
import 'repository_providers.dart';

final queueManagerControllerProvider =
    AsyncNotifierProvider<QueueManagerController, List<QueueSummary>>(
  QueueManagerController.new,
);

class QueueManagerController extends AsyncNotifier<List<QueueSummary>> {
  @override
  Future<List<QueueSummary>> build() async {
    final useCase = GetQueueSummariesUseCase(
      ref.watch(playbackRepositoryProvider),
    );
    final result = await useCase.call();
    return result.when(
      ok: (queues) => queues,
      err: (e) => throw e,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build());
  }
}
