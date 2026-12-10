import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:transfa/core/constants/assets.dart';
import 'package:transfa/core/router/routes.dart';
import 'package:transfa/core/utils/error_messages.dart';

import '../../data/models/residence.dart';
import 'residence_config.dart';
import 'residence_provider.dart';

class ResidencePage extends ConsumerStatefulWidget {
  final ResidenceConfig config;
  final VoidCallback? onEditAddress;
  final VoidCallback? onLearnMore;

  const ResidencePage({
    super.key,
    required this.config,
    this.onEditAddress,
    this.onLearnMore,
  });

  @override
  ConsumerState<ResidencePage> createState() => _ResidencePageState();
}

class _ResidencePageState extends ConsumerState<ResidencePage> {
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
  static const _greenWayGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF30D158), Color(0xFF009A49)],
  );

  final _addressController = TextEditingController();
  final _postalController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _landmarkController = TextEditingController();

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(residenceProvider).valueOrNull;
    _addressController.text = saved?.addressLine ?? '';
    _postalController.text = saved?.postalCode ?? '';
    _cityController.text = saved?.city ?? '';
    _stateController.text = saved?.state ?? '';
    _landmarkController.text = saved?.landmark ?? '';
  }

  @override
  void dispose() {
    _addressController.dispose();
    _postalController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  bool get _isAdd => widget.config.state == ResidenceState.add;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _boardWhite,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(40, 120, 40, 170),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildHeaderCard(),
                    const SizedBox(height: 30),
                    _isAdd ? _buildAddBody() : _buildMyBody(),
                  ],
                ),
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

  // ── Header ───────────────────────────────────────────────────
  Widget _buildHeaderCard() {
    return Container(
      width: 330,
      constraints: const BoxConstraints(minHeight: 190),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(35)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(Assets.residency, width: 70, height: 70),
          const SizedBox(height: 20),
          Text(
            widget.config.headerTitle,
            style: const TextStyle(
              fontFamily: 'Arial Rounded MT Bold',
              fontSize: 30,
              fontWeight: FontWeight.w600,
              height: 1.25,
              letterSpacing: 0.02,
              color: _buttonBlack,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.config.headerSubtitle,
            style: const TextStyle(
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

  // ── Add body ─────────────────────────────────────────────────
  Widget _buildAddBody() {
    return SizedBox(
      width: 330,
      child: Column(
        children: [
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
                Image.asset(Assets.homeEmoji, width: 60, height: 60),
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
                const SizedBox(height: 8),
                _inputField(
                  controller: _addressController,
                  hint: '420 Monopoly Valley, Abuja, Nigeria.',
                  maxLines: 2,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _labeledField(
            label: 'Postal code',
            controller: _postalController,
            hint: '911420',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 14),
          _labeledField(
            label: 'City',
            controller: _cityController,
            hint: 'Little Tokyo',
          ),
          const SizedBox(height: 14),
          _labeledField(
            label: 'State',
            controller: _stateController,
            hint: 'Abuja (FCT)',
          ),
          const SizedBox(height: 14),
          _labeledField(
            label: 'Landmark',
            controller: _landmarkController,
            hint: 'Eagle Square',
          ),
          const SizedBox(height: 30),
          Container(
            width: 330,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _glassWhite,
              borderRadius: BorderRadius.circular(35),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(35),
                  ),
                  child: SvgPicture.asset(
                    Assets.transfaYou,
                    width: 20,
                    height: 20,
                  ),
                ),
                const SizedBox(width: 14),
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
          const SizedBox(height: 24),
          _buildSaveButton(),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return GestureDetector(
      onTap: _saving ? null : _handleSave,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: _saving ? 0.7 : 1.0,
        child: Container(
          width: 330,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(35),
            gradient: _amazonGreenGradient,
          ),
          child: _saving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text(
                  'Continue',
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.02,
                    color: _glassWhite,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _labeledField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
  }) {
    return Container(
      width: 330,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: _glassWhite,
        borderRadius: BorderRadius.circular(35),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 14,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.02,
              color: _buttonGrey,
            ),
          ),
          const SizedBox(height: 2),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 17,
              fontWeight: FontWeight.w600,
              height: 1.5,
              letterSpacing: 0.02,
              color: _buttonBlack,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: hint,
              hintStyle: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 17,
                fontWeight: FontWeight.w400,
                color: _buttonGrey.withValues(alpha: 0.6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 17,
        fontWeight: FontWeight.w400,
        height: 1.5,
        letterSpacing: 0.02,
        color: _buttonBlack,
      ),
      decoration: InputDecoration(
        isDense: true,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        hintText: hint,
        hintStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 17,
          fontWeight: FontWeight.w400,
          color: _buttonGrey.withValues(alpha: 0.7),
        ),
      ),
    );
  }

  Widget _buildMyBody() {
    final asyncResidence = ref.watch(residenceProvider);

    return asyncResidence.when(
      // 1. Initial fetch (GET /api/v1/residence) in flight
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(child: CircularProgressIndicator()),
      ),

      // 2. Fetch failed — show the error and a retry button
      error: (error, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
        child: Column(
          children: [
            Text(
              userFacingError(error),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Roboto',
                fontSize: 16,
                fontWeight: FontWeight.w400,
                height: 1.5,
                color: _buttonGrey,
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => ref.read(residenceProvider.notifier).refresh(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(35),
                  gradient: _amazonGreenGradient,
                ),
                child: const Text(
                  'Retry',
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.02,
                    color: _glassWhite,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      // 3. Data — either a saved residence or `null` (none yet)
      data: (residence) {
        if (residence == null) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Text(
              'No residence saved yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 16,
                fontWeight: FontWeight.w400,
                height: 1.5,
                color: _buttonGrey,
              ),
            ),
          );
        }

        return SizedBox(
          width: 330,
          child: Column(
            children: [
              _buildHomeAddressCard(residence),
              const SizedBox(height: 20),
              _buildStateInfoCard(residence),
              const SizedBox(height: 20),
              _buildLandmarkCard(residence),
              const SizedBox(height: 20),
              _buildCountryCard(residence),
              const SizedBox(height: 24),
              _buildEditButton(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEditButton() {
    return GestureDetector(
      onTap: () => context.push(Routes.residenceAdd),
      child: Container(
        width: 330,
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(35),
          gradient: _amazonGreenGradient,
        ),
        child: const Text(
          'Update details',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.02,
            color: _glassWhite,
          ),
        ),
      ),
    );
  }

  Widget _buildHomeAddressCard(Residence shown) {
    return Container(
      width: 330,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _glassWhite,
        borderRadius: BorderRadius.circular(35),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(Assets.homeEmoji, width: 60, height: 60),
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
          Text(
            shown.addressLine.isEmpty ? '—' : shown.addressLine,
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 20,
              fontWeight: FontWeight.w400,
              height: 1.5,
              letterSpacing: 0.02,
              color: _buttonBlack,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStateInfoCard(Residence shown) {
    return Container(
      width: 330,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: _glassWhite,
        borderRadius: BorderRadius.circular(35),
      ),
      child: Column(
        children: [
          _buildInfoRow(
            icon: Image.asset(Assets.postbox, width: 30, height: 30),
            label: 'Postal',
            value: shown.postalCode.isEmpty ? '—' : shown.postalCode,
          ),
          _buildDivider(),
          _buildInfoRow(
            icon: Image.asset(Assets.city, width: 30, height: 30),
            label: 'City',
            value: shown.city.isEmpty ? '—' : shown.city,
          ),
          _buildDivider(),
          _buildInfoRow(
            icon: Image.asset(Assets.government, width: 30, height: 30),
            label: 'State',
            value: shown.state.isEmpty ? '—' : shown.state,
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 310,
      height: 1,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(35),
      ),
    );
  }

  Widget _buildInfoRow({
    required Widget icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 14),
          SizedBox(
            width: 58,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Roboto',
                fontSize: 17,
                fontWeight: FontWeight.w400,
                height: 1.5,
                letterSpacing: 0.02,
                color: _buttonGrey,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Roboto',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                height: 1.5,
                letterSpacing: 0.02,
                color: _buttonBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLandmarkCard(Residence shown) {
    return Container(
      width: 330,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: _glassWhite,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Image.asset(Assets.landmark, width: 30, height: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Landmark',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                      letterSpacing: 0.02,
                      color: _buttonGrey,
                    ),
                  ),
                  Text(
                    shown.landmark.isEmpty ? '—' : shown.landmark,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 17,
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
    );
  }

  Widget _buildCountryCard(Residence shown) {
    return Container(
      width: 330,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: _glassWhite,
        borderRadius: BorderRadius.circular(35),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 26,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(5)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: _greenWayGradient,
                        ),
                      ),
                    ),
                    Expanded(child: Container(color: _glassWhite)),
                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: _greenWayGradient,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                shown.country.isEmpty ? 'Nigeria' : shown.country,
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                  letterSpacing: 0.02,
                  color: _buttonBlack,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Save handler ─────────────────────────────────────────────
  Future<void> _handleSave() async {
    final address = _addressController.text.trim();
    final postal = _postalController.text.trim();
    final city = _cityController.text.trim();
    final state = _stateController.text.trim();
    final landmark = _landmarkController.text.trim();

    if (address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your address.')),
      );
      return;
    }

    final payload = Residence(
      addressLine: address,
      postalCode: postal,
      city: city,
      state: state,
      landmark: landmark,
      country: 'Nigeria',
    );

    final alreadyExists = ref.read(residenceProvider).valueOrNull != null;

    setState(() => _saving = true);
    try {
      final notifier = ref.read(residenceProvider.notifier);
      if (alreadyExists) {
        await notifier.patch(payload);
      } else {
        await notifier.save(payload);
      }
      await Future<void>.delayed(Duration.zero);

      if (!mounted) return;
      context.push(Routes.residenceMy);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Bottom nav ───────────────────────────────────────────────
  Widget _buildBottomNav(BuildContext context) {
    if (_isAdd) {
      return SizedBox(
        height: 110,
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => context.push(Routes.dailyBread),
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(35),
                    gradient: _amazonGreenGradient,
                  ),
                  child: Image.asset(
                    Assets.transfaCashGreeen,
                    width: 30,
                    height: 25,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      height: 110,
      padding: const EdgeInsets.all(30),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.push(Routes.walletWidget),
            child: Container(
              width: 50,
              height: 50,
              child: Image.asset(Assets.walletBubble, width: 30, height: 25),
            ),
          ),
        ],
      ),
    );
  }
}
