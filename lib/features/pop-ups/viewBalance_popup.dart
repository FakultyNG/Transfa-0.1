import 'dart:ui';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/assets.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/user.dart';
import '../../../data/models/wallet.dart';
import '../dashboard/presentation/share_account_screen.dart';

class ViewBalancePopup extends StatefulWidget {
  final AppUser? user;
  final num balance;
  final DedicatedVirtualAccount dva;
  final VoidCallback onCashDropTap;

  /// When set, the popup renders an error banner above the DVA row and
  /// replaces the account details with a "Try again" prompt.
  final String? errorMessage;

  /// Called when the user taps "Try again". The parent should re-fetch the
  /// DVA and re-open the popup on success.
  final Future<void> Function()? onRetry;

  const ViewBalancePopup({
    super.key,
    required this.user,
    required this.balance,
    required this.dva,
    required this.onCashDropTap,
    this.errorMessage,
    this.onRetry,
  });

  @override
  State<ViewBalancePopup> createState() => _ViewBalancePopupState();
}

class _ViewBalancePopupState extends State<ViewBalancePopup>
    with SingleTickerProviderStateMixin {
  final _shareCardKey = GlobalKey();
  bool _renderShareCard = false;
  bool _retrying = false;
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _errorMessage = widget.errorMessage;
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );
    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));
    _slideController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  String _formatBalance(num amount) {
    final formatted = AppFormat.ngn(amount);
    if (formatted.contains('.')) {
      return formatted.split('.').first;
    }
    return formatted;
  }

  bool get _hasDvaError => _errorMessage != null && _errorMessage!.isNotEmpty;

  Future<void> _retry() async {
    if (_retrying) return;
    final onRetry = widget.onRetry;
    if (onRetry == null) return;
    setState(() => _retrying = true);
    try {
      await onRetry();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  Future<void> _shareAccountCard() async {
    if (_hasDvaError) return;
    try {
      final avatarUrl = widget.user?.avatarUrl;
      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        try {
          await precacheImage(NetworkImage(avatarUrl), context);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() => _renderShareCard = true);
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final boundary =
          _shareCardKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      if (bytes == null) return;
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/transfa-account.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: 'My Transfa account details',
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to share account image.')),
      );
    } finally {
      if (mounted) setState(() => _renderShareCard = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: GestureDetector(
                  onTap: () {},
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Container(
                      width: 340,
                      decoration: BoxDecoration(
                        color: const Color(0x1AFCFCFB),
                        borderRadius: BorderRadius.circular(60),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 5,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(60),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                          child: Material(
                            color: Colors.transparent,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.02),
                                borderRadius: BorderRadius.circular(60),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 20),
                                  Container(
                                    width: 290,
                                    decoration: BoxDecoration(
                                      color: const Color.fromARGB(
                                        14,
                                        252,
                                        252,
                                        251,
                                      ),
                                      borderRadius: BorderRadius.circular(45),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                width: 60,
                                                height: 60,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(35),
                                                  gradient:
                                                      const LinearGradient(
                                                        begin:
                                                            Alignment.topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                        colors: [
                                                          Color(0xFF00BCF6),
                                                          Color(0xFF006EFF),
                                                        ],
                                                      ),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(35),
                                                  child:
                                                      widget.user?.avatarUrl ==
                                                              null ||
                                                          widget
                                                              .user!
                                                              .avatarUrl!
                                                              .isEmpty
                                                      ? const Icon(
                                                          Icons.person_rounded,
                                                          color: Colors.white,
                                                          size: 34,
                                                        )
                                                      : Image.network(
                                                          widget
                                                              .user!
                                                              .avatarUrl!,
                                                          fit: BoxFit.cover,
                                                          errorBuilder:
                                                              (
                                                                _,
                                                                _,
                                                                _,
                                                              ) => const Icon(
                                                                Icons
                                                                    .person_rounded,
                                                                color: Colors
                                                                    .white,
                                                                size: 34,
                                                              ),
                                                        ),
                                                ),
                                              ),
                                              const SizedBox(width: 20),
                                              Expanded(
                                                child: Text(
                                                  widget.user?.fullName ??
                                                      'Magic',
                                                  style: const TextStyle(
                                                    fontFamily: 'Roboto',
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: 17,
                                                    letterSpacing: 0.02,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 20),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(16),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(
                                                alpha: 0.004,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(35),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  'Transfa Balance',
                                                  style: TextStyle(
                                                    fontFamily: 'Roboto',
                                                    fontWeight: FontWeight.w400,
                                                    fontSize: 14,
                                                    letterSpacing: 0.02,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  _hasDvaError
                                                      ? '—'
                                                      : _formatBalance(
                                                          widget.balance,
                                                        ),
                                                  style: const TextStyle(
                                                    fontFamily:
                                                        'Arial Rounded MT Bold',
                                                    fontSize: 30,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 40),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    child: Column(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            left: 20,
                                          ),
                                          child: Row(
                                            children: [
                                              SizedBox(
                                                width: 40,
                                                height: 40,
                                                child: SvgPicture.asset(
                                                  Assets.CashStack,
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              const Expanded(
                                                child: Text(
                                                  'Add Cash',
                                                  style: TextStyle(
                                                    fontFamily: 'Roboto',
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 15,
                                                    letterSpacing: 0.02,
                                                    color: Color.fromARGB(
                                                      255,
                                                      185,
                                                      185,
                                                      185,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        // ── DVA row OR error banner ──
                                        if (_hasDvaError)
                                          _buildErrorBanner()
                                        else
                                          _buildDvaRow(),
                                        const SizedBox(height: 20),
                                        if (!_hasDvaError)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                _buildCopyAction(context),
                                                _buildShareAction(),
                                                _buildCashDropAction(),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 20),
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
              if (_renderShareCard)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.001,
                      child: Center(
                        child: OverflowBox(
                          maxWidth: 340,
                          maxHeight: 700,
                          child: RepaintBoundary(
                            key: _shareCardKey,
                            child: AccountShareCard(
                              user: widget.user,
                              bankName: widget.dva.bankName,
                              accountNumber: widget.dva.accountNumber,
                            ),
                          ),
                        ),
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

  Widget _buildDvaRow() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.04),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        borderRadius: BorderRadius.circular(45),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            // decoration: BoxDecoration(
            //   color: Colors.black,
            //   borderRadius: BorderRadius.circular(12),
            // ),
            child: Center(
              child: Image.asset(
                Assets.Nonbank,
                width: 40,
                height: 40,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.dva.bankName.isEmpty ? 'NomBank' : widget.dva.bankName,
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    letterSpacing: 0.02,
                    color: Color.fromARGB(255, 185, 185, 185),
                  ),
                ),
                Text(
                  widget.dva.accountNumber,
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight.w600,
                    fontSize: 17,
                    letterSpacing: 0.02,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x33FF4466),
        border: Border.all(
          color: const Color(0xFFFF4466).withValues(alpha: 0.5),
        ),
        borderRadius: BorderRadius.circular(45),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Color(0xFFFF4466),
                size: 22,
              ),
              const SizedBox(width: 10),
              const Text(
                'Could not load account',
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  letterSpacing: 0.02,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage!,
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w400,
              fontSize: 13,
              height: 1.4,
              letterSpacing: 0.02,
              color: Color(0xFFE0E0E0),
            ),
          ),
          if (widget.onRetry != null) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _retrying ? null : _retry,
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF7088), Color(0xFFF41E42)],
                  ),
                  borderRadius: BorderRadius.circular(35),
                ),
                alignment: Alignment.center,
                child: _retrying
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text(
                        'Try again',
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          letterSpacing: 0.02,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCopyAction(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: widget.dva.accountNumber));
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Account number copied')));
      },
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(35),
            ),
            child: Center(
              child: SvgPicture.asset(
                Assets.copyWhite,
                width: 20,
                height: 20,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Copy',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w400,
              fontSize: 13,
              letterSpacing: 0.02,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareAction() {
    return GestureDetector(
      onTap: _shareAccountCard,
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            // decoration: BoxDecoration(
            //   gradient: const LinearGradient(
            //     colors: [Color(0xFFFF7088), Color(0xFFF41E42)],
            //   ),
            //   borderRadius: BorderRadius.circular(35),
            // ),
            child: Center(
              child: SvgPicture.asset(
                Assets.SharingOrange,
                width: 40,
                height: 40,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Share',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w400,
              fontSize: 13,
              letterSpacing: 0.02,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashDropAction() {
    return GestureDetector(
      onTap: widget.onCashDropTap,
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4EE659), Color(0xFF4EE659)],
              ),
              borderRadius: BorderRadius.circular(35),
            ),
            child: Center(
              child: SvgPicture.asset(
                Assets.cashDrop,
                width: 20,
                height: 20,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'CashDrop',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w400,
              fontSize: 13,
              letterSpacing: 0.02,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
