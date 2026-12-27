import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Index into HomeShell's destination list (For You=0, Search=1, Library=2).
/// Plain StateProvider — no persistence, no business logic, just
/// "which tab is displayed" during the lifetime of the widget tree.
final selectedNavIndexProvider = StateProvider<int>((ref) => 0);
