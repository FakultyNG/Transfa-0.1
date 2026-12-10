import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:transfa/core/constants/assets.dart';
import 'package:transfa/shared/widgets/animated_dotted_loader.dart';
import 'package:transfa/shared/widgets/transfa_logo.dart';

class VerifyNinPopup extends StatefulWidget {
  /// Reference returned by `POST /api/v1/kyc/nin/verify` — required to
  /// confirm the OTP.
  final String otpReference;

  /// Full or masked phone number the OTP was sent to. The popup renders the
  /// last 4 digits in the header.
  final String maskedPhone;

  /// Starting countdown in seconds (defaults to 59 → "00:59").
  final int countdownSeconds;

  /// Called when the user taps "Send New Code" or when the countdown hits 0
  /// and the user taps it. The popup will call this **before** resetting the
  /// countdown, so the parent can re-request an OTP from the backend.
  final Future<void> Function()? onResend;

  /// Called when the user taps "Cancel".
  final VoidCallback? onCancel;

  /// Called with the 6-digit code. The parent is responsible for actually
  /// calling the confirm endpoint and (on success) popping the dialog with
  /// `true`.
  final Future<void> Function(String code)? onCodeSubmitted;

  const VerifyNinPopup({
    super.key,
    required this.otpReference,
    required this.maskedPhone,
    this.countdownSeconds = 59,
    this.onResend,
    this.onCancel,
    this.onCodeSubmitted,
  });

  @override
  State<VerifyNinPopup> createState() => _VerifyNinPopupState();
}

class _VerifyNinPopupState extends State<VerifyNinPopup>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  final _codeController = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _countdownTimer;
  late int _secondsLeft;

  // ── Shared design tokens ──────────────────────────────────────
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

    _secondsLeft = widget.countdownSeconds;
    _startCountdown();

    _focusNode.addListener(() {
      // The keyboard may be dismissed by the system; nothing to do here,
      // but keeping the listener attached is harmless.
    });
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _secondsLeft = widget.countdownSeconds;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          timer.cancel();
        }
      });
    });
  }

  String get _formattedCountdown {
    final minutes = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final seconds = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Last 4 digits of the phone the OTP was sent to.
  String get _lastFour {
    final digits = widget.maskedPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 4) return digits;
    return digits.substring(digits.length - 4);
  }

  Future<void> _handleSendNewCode() async {
    if (_secondsLeft > 0) return;
    // Clear the input and let the parent re-request an OTP.
    _codeController.clear();
    setState(() {});
    _requestKeyboard();
    try {
      await widget.onResend?.call();
      if (!mounted) return;
      _startCountdown();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not resend code: $e')));
    }
  }

  void _requestKeyboard() {
    if (!mounted) return;
    _focusNode.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_focusNode.hasFocus) {
        FocusScope.of(context).requestFocus(_focusNode);
      }
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _controller.dispose();
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _requestKeyboard,
                child: SizedBox(
                  width: 330,
                  height: 600,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(56),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0x80FCFCFB),
                          borderRadius: BorderRadius.circular(56),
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
                            children: [
                              _buildVerifyServiceHeader(),
                              const SizedBox(height: 12),
                              _buildCodeFrame(),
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
      ),
    );
  }

  // ============================================================
  // Header
  // ============================================================
  Widget _buildVerifyServiceHeader() {
    return SizedBox(
      height: 208,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: _buttonBlack,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(child: TransfaMark(size: 32, white: true)),
            ),
            const SizedBox(height: 20),
            const Text(
              'Verify Your NIN',
              style: TextStyle(
                fontFamily: 'Arial Rounded MT Bold',
                fontSize: 26,
                fontWeight: FontWeight.w600,
                height: 1.3,
                letterSpacing: 0.02,
                color: _buttonBlack,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'NIMC sent a verification code to your phone: $_lastFour.',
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
  // Code frame
  // ============================================================
  Widget _buildCodeFrame() {
    return SizedBox(
      height: 328,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 148,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                color: _glassWhite,
                borderRadius: BorderRadius.circular(35),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Enter the code here',
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          height: 1.5,
                          letterSpacing: 0.02,
                          color: _buttonBlack,
                        ),
                      ),
                      SizedBox(width: 10),
                      SizedBox(
                        width: 26,
                        height: 26,
                        child: AnimatedDottedLoader(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildCodeInput(),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _buildSendNewCodeButton(),
            const SizedBox(height: 12),
            _buildCancelButton(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Code input
  // ============================================================
  Widget _buildCodeInput() {
    const boxWidth = 38.0;
    const boxHeight = 48.0;
    const boxGap = 8.0;
    const totalWidth = (boxWidth * 6) + (boxGap * 5);

    return SizedBox(
      width: totalWidth,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _codeController,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                maxLength: 6,
                autofocus: true,
                showCursor: false,
                enableInteractiveSelection: false,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (value) {
                  setState(() {});
                  if (value.length == 6) {
                    widget.onCodeSubmitted?.call(value);
                  }
                },
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _requestKeyboard,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(6, (index) {
                final char = index < _codeController.text.length
                    ? _codeController.text[index]
                    : '';
                final isFilled = char.isNotEmpty;
                return Container(
                  width: boxWidth,
                  height: boxHeight,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isFilled
                        ? _amazonGreenGradient.colors.first.withValues(
                            alpha: 0.15,
                          )
                        : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    char,
                    style: const TextStyle(
                      fontFamily: 'Arial Rounded MT Bold',
                      fontSize: 22,
                      height: 1.2,
                      letterSpacing: 0,
                      color: _buttonBlack,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Send New Code
  // ============================================================
  Widget _buildSendNewCodeButton() {
    final canResend = _secondsLeft == 0;

    return GestureDetector(
      onTap: canResend ? _handleSendNewCode : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: canResend ? 1.0 : 0.85,
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: _glassWhite,
            borderRadius: BorderRadius.circular(35),
          ),
          child: Row(
            children: [
              SvgPicture.asset(
                Assets.memoReady,
                width: 26,
                height: 26,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ShaderMask(
                  shaderCallback: (bounds) =>
                      _lightingRedGradient.createShader(bounds),
                  child: const Text(
                    'Send New Code',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 17,
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                      letterSpacing: 0.02,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Text(
                _formattedCountdown,
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                  letterSpacing: 0.02,
                  color: Color(0x4D000000),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Cancel
  // ============================================================
  Widget _buildCancelButton() {
    return GestureDetector(
      onTap: widget.onCancel,
      child: Container(
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _glassWhite,
          borderRadius: BorderRadius.circular(35),
        ),
        child: ShaderMask(
          shaderCallback: (bounds) => _lightingRedGradient.createShader(bounds),
          child: const Text(
            'Cancel',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 17,
              fontWeight: FontWeight.w400,
              height: 1.5,
              letterSpacing: 0.02,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
