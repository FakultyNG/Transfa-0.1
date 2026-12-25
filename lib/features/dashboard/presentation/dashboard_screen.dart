import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:transfa/features/notifications/presentation/notifications_screen.dart';
import 'package:transfa/shared/widgets/animated_dotted_loader.dart';

import '../../../core/constants/assets.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/user.dart';
import '../../../data/models/wallet.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/transfa_logo.dart';
import '../../../shared/widgets/wallpaper_scaffold.dart';
import '../../../features/pop-ups/viewBalance_popup.dart';
import '../../../features/pop-ups/cashdrop_popup.dart';

/// iOS-style home: bell top-right, "🏠 Home" title, frosted balance widget
/// with profile + balance + Add Money pill, then a grid of app icons.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _addMoneyClicked = false;
  Timer? _unreadPoller;
  String? _preloadedAvatarUrl;

  @override
  void initState() {
    super.initState();
    _unreadPoller = Timer.periodic(const Duration(seconds: 15), (_) {
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadSupportCountProvider);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final avatarUrl = ref.read(currentUserProvider)?.avatarUrl?.trim();
    if (avatarUrl == null ||
        avatarUrl.isEmpty ||
        avatarUrl == _preloadedAvatarUrl) {
      return;
    }
    _preloadedAvatarUrl = avatarUrl;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(precacheImage(NetworkImage(avatarUrl), context));
    });
  }

  @override
  void dispose() {
    _unreadPoller?.cancel();
    super.dispose();
  }

  void _openNotificationsOverlay(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Notifications',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const NotificationsScreen();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -1), // start fully above the screen
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletProvider);
    final liveProfile = ref.watch(profileProvider);
    final sessionUser = ref.watch(currentUserProvider);
    final fetchedProfile = liveProfile.asData?.value;
    final user = fetchedProfile?.id == sessionUser?.id
        ? fetchedProfile
        : sessionUser;
    final balance = wallet.maybeWhen(
      data: (w) => w.ngnBalance,
      orElse: () => 0,
    );
    final showAddMoney = !_addMoneyClicked && (user?.showAddMoney ?? true);
    final hasUnreadNotifications =
        ref
            .watch(notificationsProvider)
            .valueOrNull
            ?.any((notification) => !notification.isRead) ??
        false;
    final unreadSupportCount =
        ref.watch(unreadSupportCountProvider).valueOrNull ?? 0;

    return WallpaperScaffold(
      darken: 0.35,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(walletProvider);
          ref.invalidate(profileProvider);
          ref.invalidate(notificationsProvider);
          ref.invalidate(unreadSupportCountProvider);
          await Future.wait([
            ref.read(walletProvider.future),
            ref.read(profileProvider.future),
            ref.read(notificationsProvider.future),
            ref.read(unreadSupportCountProvider.future),
          ]);
        },
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Spacer(flex: 1),
                      // Bell + "Home" title on the same line
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Home title (left)
                          Padding(
                            padding: const EdgeInsets.only(left: 24),
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  Assets.transfaHome,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Home',
                                  style: AppTypography.displayLarge.copyWith(
                                    color: Colors.white,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Bell with red dot (right)
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              IconButton(
                                onPressed: () =>
                                    _openNotificationsOverlay(context),
                                icon: SvgPicture.asset(
                                  Assets.notificationCenter,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              if (hasUnreadNotifications)
                                Positioned(
                                  right: 7,
                                  top: 7,
                                  child: Container(
                                    width: 9,
                                    height: 9,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFF41E42),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 50),
                      _BalanceWidget(
                        user: user,
                        balance: balance,
                        showAddMoney: showAddMoney,
                        onTap: () =>
                            _showViewBalancePopup(context, ref, user, balance),
                        onAddMoney: () => _openAddMoney(context, user, balance),
                      ),
                      const SizedBox(height: 32), // Equal spacing
                      // App icon grid
                      Builder(
                        builder: (context) {
                          final screenWidth = MediaQuery.sizeOf(context).width;
                          const pageHorizontalPadding =
                              40.0; // 20 left + 20 right
                          const spacing = 12.0;
                          const columns = 4;
                          final itemWidth =
                              (screenWidth -
                                  pageHorizontalPadding -
                                  spacing * (columns - 1)) /
                              columns;

                          return Wrap(
                            spacing: spacing,
                            runSpacing: 20,
                            children: [
                              // _HomeAppIcon(
                              //   label: 'Settings',
                              //   background: const Color(0xFF1976FF),
                              //   onTap: () => context.push(Routes.settings),
                              //   // iconScale: 1,
                              //   child: SvgPicture.asset(Assets.homeEmoji),
                              // ),
                              SizedBox(
                                width: itemWidth,
                                child: _HomeAppIcon(
                                  label: 'Settings',
                                  // background: const Color(0xFF1976FF),
                                  iconScale: 2,
                                  onTap: () => context.push(Routes.settings),
                                  child: Image.asset(
                                    Assets.settingsHome,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _HomeAppIcon(
                                  label: 'Support',
                                  badgeCount: unreadSupportCount,
                                  background: const Color(0xFF1976FF),
                                  iconScale: 1,
                                  onTap: () => context.push(Routes.support),
                                  child: SvgPicture.asset(
                                    Assets.transfaSupportHome,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _HomeAppIcon(
                                  label: 'Transfa',
                                  background: const Color(0xFF1A1A1A),
                                  onTap: () => context.push(Routes.amount),
                                  child: const TransfaMark(
                                    size: 32,
                                    white: true,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _HomeAppIcon(
                                  label: 'CashDrop',
                                  iconScale: 1,
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF00C2FF),
                                      Color(0xFF006EFF),
                                    ],
                                  ),
                                  svgAsset: Assets.cashDropHomeNew,
                                  onTap: () => _showCashDropPopup(context),
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _HomeAppIcon(
                                  label: 'Wallet',
                                  background: const Color(0xFF1A1A1A),
                                  iconScale: 1,
                                  onTap: () =>
                                      context.push(Routes.walletWidget),
                                  child: SvgPicture.asset(
                                    Assets.transfaWallet,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _HomeAppIcon(
                                  label: 'Daily Bread',
                                  onTap: () => context.push(
                                    Routes.unlockDailyCash,
                                    extra: user?.avatarUrl,
                                  ),
                                  iconScale: 1,
                                  child: SvgPicture.asset(
                                    Assets.TransfaDailyBreadHome,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openAddMoney(BuildContext context, AppUser? user, num balance) {
    if (!_addMoneyClicked && (user?.showAddMoney ?? true)) {
      setState(() => _addMoneyClicked = true);
      final updated = user?.copyWith(showAddMoney: false);
      if (updated != null) {
        ref.read(currentUserProvider.notifier).state = updated;
      }
      unawaited(_markAddMoneyClicked());
    }
    _showViewBalancePopup(context, ref, user, balance);
  }

  Future<void> _markAddMoneyClicked() async {
    try {
      await ref.read(walletRepositoryProvider).markAddMoneyClicked();
      ref.invalidate(profileProvider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
      }
    }
  }

  Future<void> _showViewBalancePopup(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
    num balance,
  ) async {
    var requestFinished = false;
    var dismissedByUser = false;
    BuildContext? progressContext;
    void dismissProgress() {
      final dialogContext = progressContext;
      if (dialogContext != null && dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }
    }

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (dialogContext) {
        progressContext = dialogContext;
        return PopScope(
          canPop: true,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop && !requestFinished) dismissedByUser = true;
          },
          child: const Center(child: AnimatedDottedLoader(radius: 18)),
        );
      },
    );

    DedicatedVirtualAccount? dva;
    num displayedBalance = balance;
    String? errorMessage;

    try {
      final walletRepository = ref.read(walletRepositoryProvider);
      final results = await Future.wait<Object>([
        walletRepository.createDva(),
        walletRepository.get(),
      ]);
      dva = results[0] as DedicatedVirtualAccount;
      displayedBalance = (results[1] as Wallet).ngnBalance;
      if (dva.accountNumber.isEmpty || dva.bankName.isEmpty) {
        errorMessage =
            'The account details could not be loaded. Please try again.';
      }
      ref.invalidate(dvaProvider);
      ref.invalidate(walletProvider);
    } catch (error) {
      errorMessage = userFacingError(error);
    }

    requestFinished = true;
    dismissProgress();
    if (!context.mounted || dismissedByUser) return;

    // If we got no DVA at all, we still show the popup with the error
    // state — a placeholder DVA object satisfies the required non-null arg.
    final effectiveDva =
        dva ??
        const DedicatedVirtualAccount(
          bankName: '—',
          accountNumber: '—',
          accountName: '—',
        );

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (dialogContext) => ViewBalancePopup(
        user: user,
        balance: displayedBalance,
        dva: effectiveDva,
        errorMessage: errorMessage,
        onRetry: () async {
          Navigator.of(dialogContext).pop();
          if (context.mounted) {
            await _showViewBalancePopup(context, ref, user, displayedBalance);
          }
        },
        onCashDropTap: () {
          Navigator.of(dialogContext).pop();
          _showCashDropPopup(context);
        },
      ),
    );
  }

  void _showCashDropPopup(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (context) => const CashDropScreen(),
    );
  }
}

class _BalanceWidget extends StatelessWidget {
  final AppUser? user;
  final num balance;
  final bool showAddMoney;
  final VoidCallback? onTap;
  final VoidCallback? onAddMoney;

  const _BalanceWidget({
    required this.user,
    required this.balance,
    required this.showAddMoney,
    this.onTap,
    this.onAddMoney,
  });

  String _formatBalance(num amount) {
    final formatted = AppFormat.ngn(amount);
    // Remove cents if present
    if (formatted.contains('.')) {
      return formatted.split('.').first;
    }
    return formatted;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            width: double.infinity,
            height: 190,
            padding: const EdgeInsets.fromLTRB(30, 30, 30, 30), // Equal padding
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(45),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User Photo - same size as service icons (60x60)
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF00BCF6), Color(0xFF006EFF)],
                    ),
                  ),
                  child: ClipOval(child: _ProfileImage(url: user?.avatarUrl)),
                ),
                const SizedBox(height: 20), // Space between photo and balance
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        _formatBalance(balance),
                        style: TextStyle(
                          fontFamily: 'Arial Rounded MT Bold',
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (showAddMoney) // Hidden after the first Add Money click
                      GestureDetector(
                        onTap: onAddMoney,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(40),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.40),
                            ),
                          ),
                          child: Text(
                            'Add Money',
                            style: AppTypography.bodyStrong.copyWith(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    if (showAddMoney) const SizedBox(width: 12),
                    GestureDetector(
                      onTap: onTap,
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: SvgPicture.asset(
                            Assets.menu,
                            width: 26,
                            height: 26,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileImage extends StatelessWidget {
  const _ProfileImage({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return const Icon(Icons.person_rounded, color: Colors.white, size: 34);
    }
    return Image.network(
      url!,
      fit: BoxFit.cover,
      cacheWidth: 160,
      filterQuality: FilterQuality.low,
      errorBuilder: (_, _, _) =>
          const Icon(Icons.person_rounded, color: Colors.white, size: 34),
    );
  }
}

class _HomeAppIcon extends StatelessWidget {
  final String label;
  final Widget? child;
  final String? svgAsset;
  final Color? background;
  final Gradient? gradient;
  final double iconScale;
  final VoidCallback? onTap;
  final int badgeCount;

  const _HomeAppIcon({
    required this.label,
    this.child,
    this.svgAsset,
    this.background,
    this.gradient,
    this.iconScale = 0.55,
    this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: background,
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: SizedBox(
                    width: 66 * iconScale,
                    height: 66 * iconScale,
                    child:
                        child ??
                        (svgAsset != null
                            ? SvgPicture.asset(svgAsset!, fit: BoxFit.contain)
                            : const SizedBox.shrink()),
                  ),
                ),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: -7,
                  top: -7,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 22),
                    height: 22,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF41E42),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTypography.body.copyWith(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
