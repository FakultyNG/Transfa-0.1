import 'package:flutter/material.dart';

class AddResidencePage extends StatelessWidget {
  const AddResidencePage({super.key});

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _boardWhite,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // ── Scrollable content ──
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(30, 120, 30, 202),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Header card
                  _buildHeaderCard(),
                  const SizedBox(height: 30),
                  // Address suggestions + info
                  _buildAddressSuggestions(),
                ],
              ),
            ),
            // ── Bottom navigation ──
            Positioned(left: 0, right: 0, bottom: 0, child: _buildBottomNav()),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Header Card  (330 × 190)
  // ============================================================
  Widget _buildHeaderCard() {
    return Container(
      width: 330,
      constraints: const BoxConstraints(minHeight: 190),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(35)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 60×60 white tile with home icon
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: _glassWhite,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 5,
                  offset: Offset.zero,
                ),
                // Inset shadow is emulated with a subtle border on web
              ],
              border: Border.all(
                color: Colors.black.withValues(alpha: 0.05),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.home_rounded,
              size: 30,
              color: _buttonBlack,
            ),
          ),
          const SizedBox(height: 20),
          // "Add Residence"
          const Text(
            'Add Residence',
            style: TextStyle(
              fontFamily: 'Arial Rounded MT Bold',
              fontSize: 30,
              fontWeight: FontWeight.w400,
              height: 1.25,
              letterSpacing: 0.02,
              color: _buttonBlack,
            ),
          ),
          const SizedBox(height: 2),
          // "Where do you live?" grey subtitle
          const Text(
            'Where do you live?',
            style: TextStyle(
              fontFamily: 'Arial Rounded MT Bold',
              fontSize: 20,
              fontWeight: FontWeight.w400,
              height: 1.5,
              letterSpacing: 0.02,
              color: _buttonGrey,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Address Suggestions  (330 × 327)
  // ============================================================
  Widget _buildAddressSuggestions() {
    return SizedBox(
      width: 330,
      child: Column(
        children: [
          // ── "Enter your address..." white card (330 × 188) ──
          Container(
            width: 330,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _glassWhite,
              borderRadius: BorderRadius.circular(35),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.home_outlined, size: 60, color: _buttonBlack),
                const SizedBox(height: 14),
                const Text(
                  'I live at...',
                  style: TextStyle(
                    fontFamily: 'Arial Rounded MT Bold',
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                    letterSpacing: 0.02,
                    color: _buttonBlack,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '420 Monopoly Valley,\nAbuja, Nigeria.',
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 20,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                    letterSpacing: 0.02,
                    color: _buttonGrey,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          // ── "Transfa & your residence" info card (330 × 109) ──
          Container(
            width: 330,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _glassWhite,
              borderRadius: BorderRadius.circular(35),
            ),
            child: Row(
              children: [
                // 40×40 red gradient icon
                Container(
                  width: 40,
                  height: 40,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(35),
                  ),
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: _lightingRedGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.people_alt_rounded,
                      size: 18,
                      color: _glassWhite,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Copy
                const Expanded(
                  child: Text(
                    'When you share your address, visitors will get Guided Tour. Transfa does not sell info.',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                      letterSpacing: 0.02,
                      color: _buttonGrey,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Bottom Navigation  (390 × 110)
  // ============================================================
  Widget _buildBottomNav() {
    return Container(
      height: 110,
      padding: const EdgeInsets.all(30),
      child: Row(
        children: [
          // "Transfa Cash" green circle
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(35),
              gradient: _amazonGreenGradient,
            ),
            child: Center(
              child: Container(
                width: 30,
                height: 25,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_glassWhite, _glassWhite.withValues(alpha: 0.7)],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
