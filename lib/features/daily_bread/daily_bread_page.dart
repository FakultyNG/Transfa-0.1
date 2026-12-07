import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:transfa/core/constants/assets.dart';
import 'package:transfa/core/router/routes.dart';
import 'package:transfa/data/models/user.dart';
import 'package:transfa/data/repositories/repositories.dart';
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
    // Same user resolution as DashboardScreen, so popups show the live user.
    final liveProfile = ref.watch(profileProvider);
    final sessionUser = ref.watch(currentUserProvider);
    final fetchedProfile = liveProfile.asData?.value;
    final AppUser? user = fetchedProfile?.id == sessionUser?.id
        ? fetchedProfile
        : sessionUser;

    return Scaffold(
      backgroundColor: _boardWhite,
      body: Stack(
        children: [
          // ── Scrollable content ──
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 202),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildBackdrop(),
                _buildStoryBox(),
                const SizedBox(height: 20),
                _buildAllRewards(context, user),
                const SizedBox(height: 20),
                _buildDailyCashPill(),
              ],
            ),
          ),
          // ── Bottom nav ──
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomNav(context),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Backdrop  (390 × 390) — purple gradient + photo
  // ============================================================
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

  // ============================================================
  // Story Box  (390 × 98) — "Daily Bread"
  // ============================================================
  Widget _buildStoryBox() {
    return Transform.translate(
      offset: const Offset(0, -70),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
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
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // All Rewards  (390 × 324) — 2×2 grid + Get Daily Cash pill
  // ============================================================
  Widget _buildAllRewards(BuildContext context, AppUser? user) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Row 1: Grocery + Cash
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
                  value: 'Rice',
                  label: 'Grocery',
                  onTap: () => _showRewardPopup(
                    context,
                    user,
                    CashDropRewardConfig.grocery(
                      rewardTitle: 'Rice',
                      rewardSubtitle: 'For another day to try again.',
                    ),
                  ),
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
                  value: '\$2.3',
                  label: 'Cash',
                  onTap: () => _showRewardPopup(
                    context,
                    user,
                    CashDropRewardConfig.cash(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Row 2: Data + Free Fees
          Row(
            children: [
              Expanded(
                child: _buildRewardCard(
                  iconGradient: _amazonGreenGradient,
                  iconWidget: Image.asset(Assets.wifi, width: 30, height: 30),
                  value: '0/2GB',
                  label: 'Data',
                  onTap: () => _showRewardPopup(
                    context,
                    user,
                    CashDropRewardConfig.data(),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildRewardCard(
                  iconGradient: _purpleWayGradient,
                  iconWidget: Image.asset(Assets.fees, width: 30, height: 30),
                  value: '0',
                  label: 'Fees',
                  onTap: () => _showRewardPopup(
                    context,
                    user,
                    CashDropRewardConfig.freeFees(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// One 168 × 100 reward card
  Widget _buildRewardCard({
    required Gradient iconGradient,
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
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    child: iconWidget,
                  ),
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
      ),
    );
  }

  // ============================================================
  // Reward popup helper — slides in from bottom, uses live user
  // ============================================================
  void _showRewardPopup(
    BuildContext context,
    AppUser? user,
    CashDropRewardConfig config,
  ) {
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
          onDone: () => Navigator.of(dialogContext).pop(),
          onAddHome: () {
            Navigator.of(dialogContext).pop();
            context.push(Routes.residenceAdd);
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

  // ============================================================
  // Get Daily Cash pill  (350 × 70)
  // ============================================================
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
          crossAxisAlignment: CrossAxisAlignment.center,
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

  // ============================================================
  // Bottom nav  (390 × 110) — Sunny Purple home bubble
  // ============================================================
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
