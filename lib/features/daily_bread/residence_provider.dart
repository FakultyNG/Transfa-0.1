import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/residence.dart';
import '../../data/repositories/repositories.dart';

final residenceProvider = AsyncNotifierProvider<ResidenceNotifier, Residence?>(
  ResidenceNotifier.new,
);

class ResidenceNotifier extends AsyncNotifier<Residence?> {
  @override
  Future<Residence?> build() => ref.read(residenceRepositoryProvider).get();

  Future<Residence> save(Residence residence) async {
    state = const AsyncLoading();
    try {
      final saved = await ref
          .read(residenceRepositoryProvider)
          .create(residence);
      // Update local state immediately...
      state = AsyncData(saved);
      // ...then refresh from the server so any listener gets the
      // server-managed fields (id, isDefault, updatedAt, etc.).
      ref.invalidateSelf();
      return saved;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<Residence> patch(Residence residence) async {
    state = const AsyncLoading();
    try {
      final saved = await ref
          .read(residenceRepositoryProvider)
          .update(residence);
      state = AsyncData(saved);
      ref.invalidateSelf();
      return saved;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> delete() async {
    state = const AsyncLoading();
    try {
      await ref.read(residenceRepositoryProvider).delete();
      state = const AsyncData(null);
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(residenceRepositoryProvider).get(),
    );
  }
}
