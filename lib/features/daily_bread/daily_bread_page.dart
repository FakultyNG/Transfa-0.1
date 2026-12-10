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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Same user resolution as DashboardScreen
    final liveProfile = ref.watch(profileProvider);
    final sessionUser = ref.watch(currentUserProvider);
    final fetchedProfile = liveProfile.asData?.value;
    final AppUser? user = fetchedProfile?.id == sessionUser?.id
        ? fetchedProfile
        : sessionUser;

    final dailyBread = ref.watch(dailyBreadProvider);
    final unread = ref.watch(dailyBreadUnreadProvider).valueOrNull;

    return Scaffold(
      backgroundColor: _boardWhite,
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            ref.read(dailyBreadProvider.notifier).refresh(),
            ref.read(dailyBreadUnreadProvider.notifier).refresh(),
          ]);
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
                  _buildStoryBox(),
                  const SizedBox(height: 20),
                  dailyBread.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(child: CircularProgressIndicator()),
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
                        _buildAllRewards(context, ref, user, bread, unread),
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

  // ── Backdrop (unchanged) ──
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
        ],
      ),
    );
  }

  // ── Story Box (unchanged) ──
  Widget _buildStoryBox() {
    return Transform.translate(
      offset: const Offset(0, -70),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Daily Bread',
            style: TextStyle(
              fontFamily: 'Arial Rounded MT Bold',
              fontSize: 30,
              fontWeight: FontWeight.w600,
              height: 1.25,
              letterSpacing: 0.02,
              color: _buttonBlack,
            ),
          ),
        ),
      ),
    );
  }

  // ── All Rewards (now reads from API) ──
  Widget _buildAllRewards(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
    DailyBread bread,
    DailyBreadUnreadCounts? unread,
  ) {
    // Format the data card value from `data.count + data.items`.
    final dataValue = bread.data.count == 0
        ? '0/2GB'
        : '${bread.data.count}/2GB';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildRewardCard(
                  iconGradient: _lightingRedGradient,
                  iconWidget: Image.asset(
                    Assets.grocery,
                    width: 30,
                    height: 30,
                  ),
                  value: bread.grocery.count == 0
                      ? 'Rice'
                      : '${bread.grocery.count}',
                  label: 'Grocery',
                  badgeCount: unread?.grocery ?? 0,
                  onTap: () => _openGrocery(context, ref, user, bread),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildRewardCard(
                  iconGradient: _amazonGreenGradient,
                  iconWidget: SvgPicture.asset(
                    Assets.transfaCashHome,
                    width: 30,
                    height: 30,
                  ),
                  value: AppFormat.ngn(bread.cash.balance),
                  label: 'Cash',
                  badgeCount: unread?.cash ?? 0,
                  onTap: () => _openCash(context, ref, user, bread),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildRewardCard(
                  iconGradient: _amazonGreenGradient,
                  iconWidget: Image.asset(Assets.wifi, width: 30, height: 30),
                  value: dataValue,
                  label: 'Data',
                  badgeCount: unread?.data ?? 0,
                  onTap: () => _openData(context, ref, user, bread),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildRewardCard(
                  iconGradient: _purpleWayGradient,
                  iconWidget: Image.asset(Assets.fees, width: 30, height: 30),
                  value: bread.fees.remaining.toString(),
                  label: 'Fees',
                  badgeCount: unread?.fees ?? 0,
                  onTap: () => _openFees(context, ref, user, bread),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRewardCard({
    required Gradient iconGradient,
    required Widget iconWidget,
    required String value,
    required String label,
    VoidCallback? onTap,
    int badgeCount = 0,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(25),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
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
            if (badgeCount > 0)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _lightingRedGradient.colors.first,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      height: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Section openers ──────────────────────────────────────────

  void _openGrocery(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
    DailyBread bread,
  ) {
    final config = bread.grocery.count == 0
        ? CashDropRewardConfig.grocery(
            rewardTitle: 'Rice',
            rewardSubtitle: 'For another day to try again.',
          )
        : CashDropRewardConfig.grocery(
            rewardTitle: 'Rice',
            rewardSubtitle:
                'You have ${bread.grocery.count} grocery gift(s) waiting.',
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
        if (context.mounted) context.push(Routes.residenceAdd);
      },
    );
  }

  void _openCash(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
    DailyBread bread,
  ) {
    _showRewardPopup(context, user, CashDropRewardConfig.cash());
  }

  void _openData(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
    DailyBread bread,
  ) {
    _showRewardPopup(context, user, CashDropRewardConfig.data());
  }

  void _openFees(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
    DailyBread bread,
  ) {
    _showRewardPopup(context, user, CashDropRewardConfig.freeFees());
  }

  // ── Reward popup helper ──────────────────────────────────────
  void _showRewardPopup(
    BuildContext context,
    AppUser? user,
    CashDropRewardConfig config, {
    VoidCallback? onAddHome,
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
          onAddHome: () {
            Navigator.of(dialogContext).pop();
            onAddHome?.call();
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

  // ── Get Daily Cash pill (unchanged) ──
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
              child: Image.asset(Assets.bread, width: 30, height: 30),
            ),
            const SizedBox(width: 6),
            const Text(
              'Daily CashDrop. Daily Bread.',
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

  // ── Bottom nav (unchanged) ──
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
