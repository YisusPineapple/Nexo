import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/item_interaction.dart';
import '../../domain/usecases/user_metrics_usecases.dart';
import 'for_you_provider.dart';
import 'repository_providers.dart';

typedef InteractionParams = ({String id, ItemType type});

final itemInteractionProvider =
    FutureProvider.family<InteractionType?, InteractionParams>(
        (ref, params) async {
  final repo = ref.watch(userMetricsRepositoryProvider);
  final result =
      await repo.getInteraction(itemId: params.id, itemType: params.type);
  return result.when(ok: (val) => val, err: (_) => null);
});

final userMetricsControllerProvider = Provider<UserMetricsController>((ref) {
  return UserMetricsController(ref);
});

class UserMetricsController {
  UserMetricsController(this._ref);
  final Ref _ref;

  Future<String?> toggleInteraction(
    String itemId,
    ItemType itemType,
    InteractionType interaction,
  ) async {
    final useCase =
        ToggleInteractionUseCase(_ref.read(userMetricsRepositoryProvider));
    final result = await useCase.call((
      itemId: itemId,
      itemType: itemType,
      interaction: interaction,
    ));
    if (result.isOk) {
      _ref.invalidate(itemInteractionProvider((id: itemId, type: itemType)));
      _ref.invalidate(forYouControllerProvider);
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }
}
