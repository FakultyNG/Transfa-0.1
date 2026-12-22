import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:transfa/core/constants/assets.dart';
import 'dart:ui' show ImageFilter;

import 'cashdrop_reward_config.dart';

class CashDropRewardPopup extends StatefulWidget {
  final CashDropRewardConfig config;
  final VoidCallback? onDone;
  final Future<void> Function()? onAddHome;
  final String? receiverNameOverride;
  final String? receiverAvatarUrlOverride;

  const CashDropRewardPopup({
    super.key,
    required this.config,
    this.onDone,
    this.onAddHome,
    this.receiverNameOverride,
    this.receiverAvatarUrlOverride,
  });

  @override
  State<CashDropRewardPopup> createState() => _CashDropRewardPopupState();
}

class _CashDropRewardPopupState extends State<CashDropRewardPopup>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // ── Shared design tokens ──────────────────────────────────────
  static const _amazonGreenGradient = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [Color(0xFF07B826), Color(0xFF4EE659)],
  );
  static const _blueWayGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF00BCF6), Color(0xFF006EFF)],
  );
  static const _glassWhite = Color(0xFFFCFCFB);
  static const _buttonBlack = Color(0xFF000000);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: 378,
                height: 440,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(45),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0x80FCFCFB), // 50% white
                        borderRadius: BorderRadius.circular(45),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildStreakNavigation(),
                            const SizedBox(height: 12),
                            _buildRewardSection(),
                            // const SizedBox(height: 12),
                            _buildBottomSection(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // 1. Streak Navigation (identical for all variants)
  // ============================================================
  Widget _buildStreakNavigation() {
    return SizedBox(
      height: 84,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Green circle with 3 stacked icons
            Container(
              width: 60,
              height: 60,

              child: SvgPicture.asset(
                Assets.cashDropIcon,
                width: 60,
                height: 60,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'CashDrop',
                style: TextStyle(
                  fontFamily: 'Arial Rounded MT Bold',
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.02,
                  color: _buttonBlack,
                ),
              ),
            ),
            // Done check circle
            GestureDetector(
              onTap: widget.onDone,
              child: Container(
                width: 40,
                height: 40,

                child: SvgPicture.asset(
                  Assets.symbolic,
                  width: 40,
                  height: 40,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 2. Reward Section (identical layout; text comes from config)
  // ============================================================
  Widget _buildRewardSection() {
    return SizedBox(
      height: 205,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Gradient headline
            ShaderMask(
              shaderCallback: (bounds) =>
                  _amazonGreenGradient.createShader(bounds),
              child: Text(
                widget.config.rewardTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Arial Rounded MT Bold',
                  fontSize: 50,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                  letterSpacing: 0.02,
                  color: Colors.white, // masked
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.config.rewardSubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Arial Rounded MT Bold',
                fontSize: 20,
                fontWeight: FontWeight.w600,
                height: 1.5,
                letterSpacing: 0.02,
                color: _buttonBlack,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.config.rewardMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Roboto',
                fontSize: 17,
                fontWeight: FontWeight.w400,
                height: 1.5,
                letterSpacing: 0.02,
                color: _buttonBlack,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 3. Bottom Section — swappable by style
  // ============================================================
  Widget _buildBottomSection() {
    switch (widget.config.receiverStyle) {
      case CashDropReceiverStyle.avatarPill:
        return _buildAvatarPillReceiver();
      case CashDropReceiverStyle.addHomeButton:
        return _buildAddHomeReceiver();
    }
  }

  /// Used by Data, Cash, Free Fees
  Widget _buildAvatarPillReceiver() {
    final resolvedName =
        widget.receiverNameOverride ?? widget.config.receiverName;
    final resolvedAvatar =
        widget.receiverAvatarUrlOverride ?? widget.config.receiverImageUrl;

    return SizedBox(
      height: 108,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          height: 84,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0x1AFCFCFB),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _blueWayGradient,
                  image: resolvedAvatar != null && resolvedAvatar.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(resolvedAvatar),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: resolvedAvatar == null || resolvedAvatar.isEmpty
                    ? const Icon(
                        Icons.face_rounded,
                        size: 32,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      resolvedName,
                      style: const TextStyle(
                        fontFamily: 'Arial Rounded MT Bold',
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                        letterSpacing: 0.02,
                        color: _buttonBlack,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Used by Grocery
  Widget _buildAddHomeReceiver() {
    return SizedBox(
      height: 108,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Center(
          child: GestureDetector(
            onTap: () => widget.onAddHome?.call(),
            child: Container(
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: _glassWhite,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.max,
                children: [
                  Image.asset(Assets.homeEmoji, width: 30, height: 30),
                  const SizedBox(width: 10),
                  Text(
                    widget.config.addHomeLabel,
                    style: const TextStyle(
                      fontFamily: 'Arial Rounded MT Bold',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                      letterSpacing: 0.02,
                      color: _buttonBlack,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
