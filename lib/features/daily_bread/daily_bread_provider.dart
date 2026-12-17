import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/daily_bread.dart';
import '../../data/repositories/repositories.dart';

final dailyBreadProvider =
    AsyncNotifierProvider<DailyBreadNotifier, DailyBread>(
      DailyBreadNotifier.new,
    );

class DailyBreadNotifier extends AsyncNotifier<DailyBread> {
  @override
  Future<DailyBread> build() async {
    debugPrint('[DailyBread] GET /daily-bread — fetching…');
    try {
      final result = await ref.read(dailyBreadRepositoryProvider).get();
      debugPrint(
        '[DailyBread] success: grocery=${result.grocery.count}, '
        'cash=${result.cash.count}, data=${result.data.count}, '
        'fees=${result.fees.count}, '
        'cashBalance=${result.cashBread.balance}, '
        'residence.exists=${result.residence.exists}',
      );
      return result;
    } catch (e) {
      debugPrint('[DailyBread] error: $e');
      rethrow;
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(dailyBreadRepositoryProvider).get(),
    );
  }

  Future<void> openGift(String id) async {
    await ref.read(dailyBreadRepositoryProvider).openGift(id);
    await refresh();
  }

  Future<void> confirmResidence(String id) async {
    await ref.read(dailyBreadRepositoryProvider).confirmResidence(id);
    await refresh();
  }
}
