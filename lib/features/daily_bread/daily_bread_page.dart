import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:transfa/core/constants/assets.dart';
import 'package:transfa/core/router/routes.dart';
import 'package:transfa/core/utils/formatters.dart';
import 'package:transfa/data/models/daily_bread.dart';
import 'package:transfa/data/models/user.dart';
import 'package:transfa/data/repositories/repositories.dart';
import 'package:transfa/features/daily_bread/daily_bread_provider.dart';
import 'package:transfa/features/pop-ups/dailyBread/cashdrop_reward_config.dart';
import 'package:transfa/features/pop-ups/dailyBread/cashdrop_reward_popup.dart';
import 'package:transfa/shared/widgets/homeFab.dart';
import 'package:transfa/shared/widgets/animated_dotted_loader.dart';

class DailyBreadPage extends ConsumerWidget {
  const DailyBreadPage({super.key});

  // Shared tokens
  static const _boardWhite = Color(0xFFEEEEF1);
  static const _glassWhite = Color(0xFFFCFCFB);
  static const _buttonBlack = Color(0xFF000000);
  static const _buttonGrey = Color(0xFF8A8A8C);

  static const _amazonGreenGradient = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [Color(0xFF07B826), Color(0xFF4EE659)],
  );
  static const _lightingRedGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFF7088), Color(0xFFF41E42)],
  );
  static const _purpleWayGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFB571E3), Color(0xFF7E2FFF)],
  );
  static const _sunnyPurpleGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFC30F), Color(0xFF9747FF)],
  );

  // ─────────────────────────────────────────────────────────────
  // Admin-configurable strings. When `GET /api/v1/daily-bread`
  // returns a `config` block (or when a dedicated config endpoint
  // lands), replace these with `bread.config.screenTitle` etc.
  // ─────────────────────────────────────────────────────────────
  static const _headerTitle = 'Daily Bread';
  static const _cashPillText = 'Daily CashDrop. Daily Bread.';
  static const _cashPillIcon = Assets.bread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liveProfile = ref.watch(profileProvider);
    final sessionUser = ref.watch(currentUserProvider);
    final fetchedProfile = liveProfile.asData?.value;
    final AppUser? user = fetchedProfile?.id == sessionUser?.id
        ? fetchedProfile
        : sessionUser;

    final dailyBread = ref.watch(dailyBreadProvider);

    return Scaffold(
      backgroundColor: _boardWhite,
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(dailyBreadProvider.notifier).refresh();
        },
        child: Stack(
          children: [
            SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 202),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildBackdrop(),
                  dailyBread.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(child: AnimatedDottedLoader()),
                    ),
                    error: (error, _) => Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 40,
                      ),
                      child: Column(
                        children: [
                          Text(
                            error.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _buttonGrey,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () =>
                                ref.read(dailyBreadProvider.notifier).refresh(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(35),
                                gradient: _amazonGreenGradient,
                              ),
                              child: const Text(
                                'Retry',
                                style: TextStyle(
                                  color: _glassWhite,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    data: (bread) =>
                        _buildAllRewards(context, ref, user, bread),
                  ),
                  const SizedBox(height: 20),
                  _buildDailyCashPill(),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomNav(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackdrop() {
    return SizedBox(
      width: double.infinity,
      height: 390,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(gradient: _purpleWayGradient),
          ),
          Image.asset(Assets.usdBillHand, fit: BoxFit.cover),
          Positioned(left: 0, right: 0, bottom: 32, child: _buildStoryBox()),
        ],
      ),
    );
  }

  Widget _buildStoryBox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          _headerTitle,
          style: const TextStyle(
            fontFamily: 'Arial Rounded MT Bold',
            fontSize: 30,
            fontWeight: FontWeight.w600,
            height: 1.25,
            letterSpacing: 0.02,
            color: _buttonBlack,
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // All Rewards
  //
  // Card values come from `/daily-bread`. No badge counts.
  //  • Grocery — `grocery.items.first.title` (e.g. "12KG Garri")
  //  • Cash    — `cashBread.balance`          (e.g. ₦500)
  //  • Data    — `data.items.first.title` if present,
  //              else fall back to "0/2GB"
  //  • Fees    — `fees.remaining`             (e.g. "10")
  // ─────────────────────────────────────────────────────────────
  Widget _buildAllRewards(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
    DailyBread bread,
  ) {
    final groceryTitle = bread.grocery.items.isNotEmpty
        ? bread.grocery.items.first.title
        : 'Rice';
    final grocerySubtitle = bread.grocery.items.isNotEmpty
        ? bread.grocery.items.first.subtitle
        : 'For another day to try again.';
    final groceryMessage = bread.grocery.items.isNotEmpty
        ? bread.grocery.items.first.description
        : null;

    final cashValue = AppFormat.ngn(bread.cash.balance);
    final dataValue = bread.data.items.isNotEmpty
        ? bread.data.items.first.title
        : '0GB';
    final dataSubtitle = bread.data.items.isNotEmpty
        ? bread.data.items.first.subtitle
        : 'To create new memories.';
    final dataMessage = bread.data.items.isNotEmpty
        ? bread.data.items.first.description
        : null;

    final feesValue = bread.fees.remaining.toString();
    final feesSubtitle = bread.fees.items.isNotEmpty
        ? bread.fees.items.first.subtitle
        : '0 Free Payments. Anywhere.';
    final feesMessage = bread.fees.items.isNotEmpty
        ? bread.fees.items.first.description
        : null;

    // Only open a reward popup when there is an available reward to show.
    final hasGroceryReward = bread.grocery.items.isNotEmpty;
    final hasCashReward = bread.cash.balance > 0;
    final hasDataReward = bread.data.items.isNotEmpty;
    final hasFeesReward = bread.fees.remaining > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildRewardCard(
                  iconWidget: Image.asset(
                    Assets.grocery,
                    width: 30,
                    height: 30,
                  ),
                  value: groceryTitle,
                  label: 'Grocery',
                  onTap: hasGroceryReward
                      ? () => _openGrocery(
                          context,
                          ref,
                          user,
                          bread,
                          rewardTitle: groceryTitle,
                          rewardSubtitle: grocerySubtitle,
                          rewardMessage: groceryMessage,
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildRewardCard(
                  iconWidget: SvgPicture.asset(
                    Assets.transfaCashHome,
                    width: 30,
                    height: 30,
                  ),
                  value: cashValue,
                  label: 'Cash',
                  onTap: hasCashReward
                      ? () => _openCash(
                          context,
                          user,
                          bread,
                          rewardTitle: cashValue,
                        )
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildRewardCard(
                  iconWidget: Image.asset(Assets.wifi, width: 30, height: 30),
                  value: dataValue,
                  label: 'Data',
                  onTap: hasDataReward
                      ? () => _openData(
                          context,
                          user,
                          bread,
                          rewardTitle: dataValue,
                          rewardSubtitle: dataSubtitle,
                          rewardMessage: dataMessage,
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildRewardCard(
                  iconWidget: Image.asset(Assets.fees, width: 30, height: 30),
                  value: feesValue,
                  label: 'Fees',
                  onTap: hasFeesReward
                      ? () => _openFees(
                          context,
                          user,
                          bread,
                          rewardTitle: '$feesValue Fees',
                          rewardSubtitle: feesSubtitle,
                          rewardMessage: feesMessage,
                        )
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRewardCard({
    required Widget iconWidget,
    required String value,
    required String label,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(25),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(25),
        child: Container(
          height: 100,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _glassWhite,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  SizedBox(width: 30, height: 30, child: iconWidget),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Arial Rounded MT Bold',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        letterSpacing: 0.02,
                        color: _buttonGrey,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  letterSpacing: 0.02,
                  color: _buttonBlack,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Section openers — all read from the API, no hardcoded titles
  // ─────────────────────────────────────────────────────────────

  void _openGrocery(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
    DailyBread bread, {
    required String rewardTitle,
    required String rewardSubtitle,
    String? rewardMessage,
  }) {
    final config = bread.residence.exists
        ? CashDropRewardConfig(
            type: CashDropRewardType.grocery,
            rewardTitle: rewardTitle,
            rewardSubtitle: rewardSubtitle,
            rewardMessage:
                rewardMessage ??
                'We\'ll deliver to your home 🏡\nKeep using CashDrop every day.',
            receiverName: user?.fullName ?? 'User',
            receiverImageUrl: user?.avatarUrl,
          )
        : CashDropRewardConfig.grocery(
            rewardTitle: rewardTitle,
            rewardSubtitle: rewardSubtitle,
            rewardMessage: rewardMessage,
          );
    _showRewardPopup(
      context,
      user,
      config,
      onAddHome: () async {
        if (bread.grocery.items.isNotEmpty) {
          await ref
              .read(dailyBreadProvider.notifier)
              .confirmResidence(bread.grocery.items.first.id);
        }
        if (!context.mounted) return;

        final saved = await context.push<bool>(
          Routes.residenceAdd,
          extra: () => context.pop(true),
        );
        if (!context.mounted || saved != true) return;

        await ref.read(dailyBreadProvider.notifier).refresh();
        if (!context.mounted) return;
        final updatedBread = await ref.read(dailyBreadProvider.future);
        if (!context.mounted) return;
        _openGrocery(
          context,
          ref,
          user,
          updatedBread,
          rewardTitle: rewardTitle,
          rewardSubtitle: rewardSubtitle,
          rewardMessage: rewardMessage,
        );
      },
    );
  }

  void _openCash(
    BuildContext context,
    AppUser? user,
    DailyBread bread, {
    required String rewardTitle,
  }) {
    _showRewardPopup(
      context,
      user,
      CashDropRewardConfig.cash(rewardTitle: rewardTitle),
    );
  }

  void _openData(
    BuildContext context,
    AppUser? user,
    DailyBread bread, {
    required String rewardTitle,
    required String rewardSubtitle,
    String? rewardMessage,
  }) {
    _showRewardPopup(
      context,
      user,
      CashDropRewardConfig.data(
        rewardTitle: rewardTitle,
        rewardSubtitle: rewardSubtitle,
        rewardMessage: rewardMessage,
      ),
    );
  }

  void _openFees(
    BuildContext context,
    AppUser? user,
    DailyBread bread, {
    required String rewardTitle,
    required String rewardSubtitle,
    String? rewardMessage,
  }) {
    _showRewardPopup(
      context,
      user,
      CashDropRewardConfig.freeFees(
        rewardTitle: rewardTitle,
        rewardSubtitle: rewardSubtitle,
        rewardMessage: rewardMessage,
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Reward popup helper
  // ─────────────────────────────────────────────────────────────
  void _showRewardPopup(
    BuildContext context,
    AppUser? user,
    CashDropRewardConfig config, {
    Future<void> Function()? onAddHome,
    VoidCallback? onDone,
  }) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Reward',
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return CashDropRewardPopup(
          config: config,
          receiverNameOverride: user?.fullName ?? 'User',
          receiverAvatarUrlOverride: user?.avatarUrl,
          onDone: onDone ?? () => Navigator.of(dialogContext).pop(),
          onAddHome: () async {
            Navigator.of(dialogContext).pop();
            await onAddHome?.call();
          },
        );
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  Widget _buildDailyCashPill() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        height: 70,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          color: _glassWhite,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 30,
              height: 30,
              child: Image.asset(_cashPillIcon, width: 30, height: 30),
            ),
            const SizedBox(width: 6),
            const Text(
              _cashPillText,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 17,
                fontWeight: FontWeight.w400,
                height: 1.5,
                letterSpacing: 0.02,
                color: _buttonGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return SizedBox(
      height: 110,
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Row(
          children: [
            GestureDetector(
              onTap: () {},
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(35),
                  gradient: _sunnyPurpleGradient,
                ),
                alignment: Alignment.center,
                child: HomeFab(onTap: () => context.go(Routes.dashboard)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
