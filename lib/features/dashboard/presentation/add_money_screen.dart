import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/assets.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/error_messages.dart';
import '../../../data/models/user.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/transfa_logo.dart';
import '../../../shared/widgets/wallpaper_scaffold.dart';
import '../../../features/pop-ups/cashdrop_popup.dart';
import '../../../features/pop-ups/transfaAccountShare_popup.dart';

class AddMoneyScreen extends ConsumerWidget {
  const AddMoneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dva = ref.watch(dvaProvider);
    final sessionUser = ref.watch(currentUserProvider);
    final profileUser = ref
        .watch(profileProvider)
        .maybeWhen(data: (user) => user, orElse: () => sessionUser);
    final cashDropImage = ref
        .watch(cashDropStatusProvider)
        .maybeWhen(
          data: (status) => status.profileImageUrl,
          orElse: () => null,
        );
    final shareUser = profileUser?.copyWith(
      avatarUrl: cashDropImage ?? profileUser.avatarUrl,
    );

    final accountNumber = dva.maybeWhen(
      data: (d) => d.accountNumber,
      orElse: () => '',
    );
    final bankName = dva.maybeWhen(data: (d) => d.bankName, orElse: () => '');

    final hasAccount =
        accountNumber.isNotEmpty && bankName.isNotEmpty && bankName != '—';

    String? errorMessage;
    if (dva.hasError) {
      errorMessage = userFacingError(dva.error!);
    } else if (dva.hasValue && !hasAccount) {
      errorMessage =
          'Your funding account is not ready yet. Pull to refresh or try again.';
    }

    return WallpaperScaffold(
      darken: 0.55,
      blur: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              key: const Key('add-money-background'),
              behavior: HitTestBehavior.opaque,
              onTap: () => context.go(Routes.walletWidget),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              children: [
                const Spacer(flex: 2),
                const _IntroWidget(),
                const SizedBox(height: 22),
                if (errorMessage != null)
                  _ErrorCard(
                    message: errorMessage,
                    onRetry: () async {
                      ref.invalidate(dvaProvider);
                      await ref.read(dvaProvider.future).catchError((_) {
                        // Swallow — the widget's watch will re-render with the
                        // new error state.
                      });
                    },
                  )
                else if (dva.isLoading)
                  const _LoadingCard()
                else
                  _ShareWidget(
                    user: shareUser,
                    account: _formatAccount(accountNumber),
                    rawAccount: accountNumber,
                    bankName: bankName,
                  ),
                const Spacer(flex: 3),
                const Spacer(flex: 1),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatAccount(String account) {
    return account.replaceAllMapped(
      RegExp(r'(\d{3})(\d{3})(\d{4})'),
      (m) => '${m[1]} ${m[2]} ${m[3]}',
    );
  }
}

// ============================================================
// INTRO WIDGET
// ============================================================

class _IntroWidget extends StatelessWidget {
  const _IntroWidget();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 22, 24, 26),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(
                  Assets.transfaCash,
                  width: 55,
                  height: 55,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Add Money',
                style: AppTypography.displayMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 28,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ask anyone to Transfa money to you and get it right away.',
                style: AppTypography.body.copyWith(
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LOADING CARD
// ============================================================

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withValues(alpha: 0.32)),
          ),
          child: const Center(
            child: SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ERROR CARD
// ============================================================

class _ErrorCard extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0x33FF4466),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: const Color(0xFFFF4466).withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFFF4466),
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Could not load your funding account',
                      style: AppTypography.subheading.copyWith(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                message,
                style: AppTypography.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: onRetry,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF7088), Color(0xFFF41E42)],
                    ),
                    borderRadius: BorderRadius.circular(35),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Try again',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      letterSpacing: 0.02,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SHARE WIDGET (only rendered when data is valid)
// ============================================================

class _ShareWidget extends StatefulWidget {
  final AppUser? user;
  final String account; // formatted, e.g. "012 345 6789"
  final String rawAccount; // unformatted, e.g. "0123456789"
  final String bankName;
  const _ShareWidget({
    required this.user,
    required this.account,
    required this.rawAccount,
    required this.bankName,
  });

  @override
  State<_ShareWidget> createState() => _ShareWidgetState();
}

class _ShareWidgetState extends State<_ShareWidget> {
  bool _isCopied = false;

  void _showCashDropPopup() {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (context) => const CashDropScreen(),
    );
  }

  void _showTransfaAccountSharePopup() {
    if (widget.rawAccount.length != 10 || widget.bankName == 'Bank') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account details are still loading.')),
      );
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (context) => TransfaAccountSharePopup(
        user: widget.user,
        bankName: widget.bankName,
        accountNumber: widget.rawAccount,
      ),
    );
  }

  void _handleCopy() {
    Clipboard.setData(ClipboardData(text: widget.rawAccount));
    setState(() => _isCopied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isCopied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withValues(alpha: 0.32)),
          ),
          child: Column(
            children: [
              _buildHeader(),
              const SizedBox(height: 18),
              _buildActionRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Center(child: TransfaMark(size: 26, white: true)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.bankName,
                style: AppTypography.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 16,
                ),
              ),
              Text(
                widget.account,
                style: AppTypography.heading.copyWith(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _CopyPill(isCopied: _isCopied, onTap: _handleCopy),
        GestureDetector(
          onTap: _showTransfaAccountSharePopup,
          child: const _ActionPill(
            label: 'Share',
            svgAsset: Assets.sharingRoundedRed,
          ),
        ),
        GestureDetector(
          onTap: _showCashDropPopup,
          child: const _ActionPill(
            label: 'CashDrop',
            svgAsset: Assets.cashDropRoundedBlue,
          ),
        ),
      ],
    );
  }
}

class _CopyPill extends StatelessWidget {
  final bool isCopied;
  final VoidCallback onTap;
  const _CopyPill({required this.isCopied, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: 56,
            height: 56,
            decoration: const BoxDecoration(shape: BoxShape.circle),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
                child: SvgPicture.asset(
                  isCopied ? Assets.copyInactive : Assets.copyActive,
                  key: ValueKey(isCopied),
                  width: 56,
                  height: 56,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Copy',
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

class _ActionPill extends StatelessWidget {
  final String label;
  final String svgAsset;
  const _ActionPill({required this.label, required this.svgAsset});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: SvgPicture.asset(
              svgAsset,
              width: 56,
              height: 56,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: AppTypography.body.copyWith(color: Colors.white, fontSize: 14),
        ),
      ],
    );
  }
}
