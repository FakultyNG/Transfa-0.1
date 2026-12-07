import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:transfa/core/constants/assets.dart';
import 'package:transfa/core/router/routes.dart';
import 'package:transfa/features/pop-ups/dailyBread/verify_nin_popup.dart';

class UnlockDailyCashPage extends StatefulWidget {
  const UnlockDailyCashPage({super.key, this.avatarUrl});

  /// Optional avatar URL (Magic Payma's face shot). Falls back to a face icon.
  final String? avatarUrl;

  @override
  State<UnlockDailyCashPage> createState() => _UnlockDailyCashPageState();
}

class _UnlockDailyCashPageState extends State<UnlockDailyCashPage> {
  // ── Corrected tokens from the Figma export ────────────────────
  static const _boardWhite = Color(0xFFEEEEF1);
  static const _glassWhite = Color(0xFFFCFCFB);
  static const _buttonBlack = Color(0xFF000000);
  static const _symbolGrey = Color(0xFFB3B3B7);
  static const _ninLength = 11;

  static const _amazonGreenGradient = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [Color(0xFF07B826), Color(0xFF4EE659)],
  );
  static const _sunnyPurpleGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFC30F), Color(0xFF9747FF)],
  );

  // ── State ────────────────────────────────────────────────────
  final TextEditingController _ninController = TextEditingController();
  final FocusNode _ninFocusNode = FocusNode();
  bool _ninFilled = false;

  @override
  void dispose() {
    _ninController.dispose();
    _ninFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _boardWhite,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 98, 20, 140),
                child: Column(
                  children: [
                    _buildBubbleCluster(),
                    const SizedBox(height: 60),
                    const Text(
                      'Get your very\nfirst CashDrop.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Arial Rounded MT Bold',
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        letterSpacing: 0.02,
                        color: _buttonBlack,
                      ),
                    ),
                    const Text(
                      'from Magic.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Arial Rounded MT Bold',
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        letterSpacing: 0.02,
                        color: Color.fromARGB(255, 157, 157, 160),
                      ),
                    ),
                    const SizedBox(height: 30),
                    _buildNinMemoCard(context),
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
      ),
    );
  }

  // ============================================================
  // Bubble cluster (unchanged)
  // ============================================================
  Widget _buildBubbleCluster() {
    return SizedBox(
      width: 144.83,
      height: 144.83,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(1000),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                child: Container(
                  decoration: BoxDecoration(
                    color: _glassWhite.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(1000),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 5,
                        offset: Offset.zero,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 5,
                        spreadRadius: -1,
                        offset: Offset.zero,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(top: 0, child: _buildFaceShotBubble()),
          Positioned(
            top: 19,
            left: -50,
            child: _buildCircleBubble(
              size: 64,
              child: SvgPicture.asset(
                Assets.dollar,
                width: 64,
                height: 64,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: 124,
            left: -5,
            child: _buildCircleBubble(
              size: 64,
              color: const Color(0xFFF9F1F1),
              child: SvgPicture.asset(
                Assets.powerIconn,
                width: 64,
                height: 64,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: -60,
            left: 40,
            child: _buildCircleBubble(
              size: 64,
              child: SvgPicture.asset(
                Assets.fire,
                width: 64,
                height: 64,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: 19,
            right: -50,
            child: _buildCircleBubble(
              size: 64,
              color: _glassWhite.withValues(alpha: 0.9),
              child: SvgPicture.asset(
                Assets.internet,
                width: 64,
                height: 64,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: 124,
            right: -35,
            child: _buildCircleBubble(
              size: 64,
              child: SvgPicture.asset(
                Assets.groceryRed,
                width: 64,
                height: 64,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaceShotBubble() {
    return Container(
      width: 144.83,
      height: 144.83,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: widget.avatarUrl != null
            ? Image.network(
                widget.avatarUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _initialAvatar(),
              )
            : _initialAvatar(),
      ),
    );
  }

  Widget _initialAvatar() => const Center(
    child: Icon(Icons.face_rounded, size: 72, color: Colors.white),
  );

  Widget _buildCircleBubble({
    required double size,
    Gradient? gradient,
    Color? color,
    required Widget child,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: gradient,
        color: gradient == null ? color : null,
      ),
      alignment: Alignment.center,
      child: child,
    );
  }

  // ============================================================
  // NIN memo card — 11-digit input + tappable arrow
  // ============================================================
  Widget _buildNinMemoCard(BuildContext context) {
    return Container(
      width: 330,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 50),
      decoration: BoxDecoration(
        color: _glassWhite.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(45),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 25,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Enter NIN pill ──
          Container(
            width: double.infinity,
            height: 58,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _glassWhite,
              borderRadius: BorderRadius.circular(35),
            ),
            child: Row(
              children: [
                // Green Secure circle
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _amazonGreenGradient,
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.asset(
                    Assets.accountLocked,
                    width: 16,
                    height: 16,
                    color: _glassWhite,
                  ),
                ),
                const SizedBox(width: 10),

                // ── 11-digit text input ──
                Expanded(
                  child: TextField(
                    controller: _ninController,
                    focusNode: _ninFocusNode,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(_ninLength),
                    ],
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 17,
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                      letterSpacing: 0.02,
                      color: _buttonBlack,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: 'Enter your NIN...',
                      hintStyle: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                        height: 1.5,
                        letterSpacing: 0.02,
                        color: _symbolGrey,
                      ),
                    ),
                    onChanged: (value) {
                      final filled = value.length == _ninLength;
                      if (filled != _ninFilled) {
                        setState(() => _ninFilled = filled);
                      }
                    },
                    onSubmitted: (_) {
                      if (_ninFilled) _openVerifyNin(context);
                    },
                  ),
                ),
                const SizedBox(width: 6),

                // ── Continue arrow — tappable when 11 digits entered ──
                SizedBox(
                  width: 36,
                  height: 36,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _ninFilled ? () => _openVerifyNin(context) : null,
                      customBorder: const CircleBorder(),
                      child: Center(
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: _ninFilled ? 1.0 : 0.4,
                          child: SvgPicture.asset(
                            Assets.continueArrow,
                            width: 30,
                            height: 30,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Add your NIN to get Daily Bread.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 16,
              fontWeight: FontWeight.w500,
              height: 1.4,
              letterSpacing: 0.02,
              color: _buttonBlack,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Open Verify NIN popup — only called when input is complete
  // ============================================================
  Future<void> _openVerifyNin(BuildContext context) async {
    _ninFocusNode.unfocus();

    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (dialogContext) => VerifyNinPopup(
        displayedCode: _ninController.text,

        onCancel: () => Navigator.of(dialogContext).pop(false),
        onCodeSubmitted: (code) async {
          // TODO: replace with real NIN verification
          await Future<void>.delayed(const Duration(milliseconds: 600));
          if (dialogContext.mounted) Navigator.of(dialogContext).pop(true);
        },
      ),
    );
    if (verified == true && context.mounted) {
      context.go(Routes.dailyBread);
    }
  }

  // ============================================================
  // Bottom nav — Sunny Purple home bubble
  // ============================================================
  Widget _buildBottomNav(BuildContext context) {
    return SizedBox(
      height: 110,
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => context.go(Routes.dashboard),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(35),
                  gradient: _sunnyPurpleGradient,
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(
                  Assets.transfaHome,
                  width: 26,
                  height: 26,
                  colorFilter: const ColorFilter.mode(
                    _glassWhite,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
