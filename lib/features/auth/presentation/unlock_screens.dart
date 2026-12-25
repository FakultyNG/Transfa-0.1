import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:local_auth/local_auth.dart';
import 'package:transfa/shared/widgets/async_action_button.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../data/api/api_exception.dart';
import '../../../data/api/device_identity.dart';
import '../../../data/repositories/repositories.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:transfa/shared/widgets/animated_dotted_loader.dart';

import '../../../core/constants/assets.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../../core/router/routes.dart';
import '../../../core/security/app_lock_state.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/keypad_button.dart';
import '../../../shared/widgets/wallpaper_scaffold.dart';
import '../../../shared/widgets/transfa_logo.dart';
import 'create_pin_screen.dart';

class _LockscreenShell extends StatelessWidget {
  final Widget header;
  final int length;
  final int filled;
  final ValueChanged<String> onKey;
  final VoidCallback onBack;
  final VoidCallback? onBiometric;
  final Widget? leftButton;
  final Widget? rightButton;
  final bool busy;

  const _LockscreenShell({
    required this.header,
    required this.length,
    required this.filled,
    required this.onKey,
    required this.onBack,
    this.onBiometric,
    this.leftButton,
    this.rightButton,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return WallpaperScaffold(
      darken: 0.55,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 80, 20, 24),
        child: Column(
          children: [
            header,
            const SizedBox(height: 26),
            _Dots(length: length, filled: filled),
            const SizedBox(height: 22),
            Opacity(
              opacity: busy ? 0.4 : 1.0,
              child: IgnorePointer(
                ignoring: busy,
                child: _Keypad(
                  onTap: onKey,
                  onBack: onBack,
                  onBiometric: onBiometric,
                ),
              ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                leftButton ?? const SizedBox(),
                const SizedBox(width: 12),
                rightButton ?? const SizedBox(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  final int length;
  final int filled;
  const _Dots({required this.length, required this.filled});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (i) {
        final isFilled = i < filled;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 12),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: isFilled ? Colors.white : Colors.transparent,
            border: Border.all(color: Colors.white, width: 1.4),
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }
}

class _Keypad extends StatelessWidget {
  final ValueChanged<String> onTap;
  final VoidCallback onBack;
  final VoidCallback? onBiometric;
  const _Keypad({required this.onTap, required this.onBack, this.onBiometric});

  Widget _row(List<String> keys) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: keys
          .map((k) => KeypadButton(digit: k, onTap: () => onTap(k)))
          .toList(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _row(['1', '2', '3']),
        _row(['4', '5', '6']),
        _row(['7', '8', '9']),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              SizedBox(
                width: 78,
                height: 78,
                child: onBiometric == null
                    ? null
                    : Semantics(
                        button: true,
                        label: 'Unlock with biometrics',
                        child: IconButton(
                          key: const Key('unlock-biometric'),
                          onPressed: onBiometric,
                          icon: SvgPicture.asset(
                            Assets.faceId,
                            width: 34,
                            height: 34,
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
              ),
              KeypadButton(digit: '0', onTap: () => onTap('0')),
              SizedBox(
                width: 78,
                height: 78,
                child: Semantics(
                  button: true,
                  label: 'Delete passcode digit',
                  child: IconButton(
                    key: const Key('unlock-delete'),
                    onPressed: onBack,
                    icon: SvgPicture.asset(
                      Assets.DeletePasscode,
                      width: 40,
                      height: 40,
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PillTextButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PillTextButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 15),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: AppTypography.body.copyWith(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RedCancelPill extends StatelessWidget {
  final VoidCallback onTap;
  const _RedCancelPill({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        width: 130,
        padding: const EdgeInsets.symmetric(horizontal: 36),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primaryLight, AppColors.primary],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.30),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          'Cancel',
          style: AppTypography.body.copyWith(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class UnlockPasscodeScreen extends ConsumerStatefulWidget {
  const UnlockPasscodeScreen({
    super.key,
    this.phoneNumber,
    this.dismissOnUnlock = false,
  });

  final String? phoneNumber;

  /// When true, unlocking pops this screen and reveals the existing navigation
  /// stack, preserving the exact page, popup, or bottom sheet state.
  final bool dismissOnUnlock;

  @override
  ConsumerState<UnlockPasscodeScreen> createState() =>
      _UnlockPasscodeScreenState();
}

class _UnlockPasscodeScreenState extends ConsumerState<UnlockPasscodeScreen> {
  String _code = '';
  bool _loading = false;
  bool _autoBiometricAttempted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_attemptAutomaticBiometricUnlock());
    });
  }

  @override
  void dispose() {
    if (widget.dismissOnUnlock) {
      ref.read(unlockOverlayActiveProvider.notifier).state = false;
    }
    super.dispose();
  }

  Future<void> _attemptAutomaticBiometricUnlock() async {
    if (_autoBiometricAttempted || !mounted) return;
    _autoBiometricAttempted = true;
    try {
      final status = await ref.read(biometricStatusProvider.future);
      if (!mounted || !status.enabled || _loading || _code.isNotEmpty) return;
      await _unlockWithBiometrics(showErrors: false);
    } catch (_) {
      // Status lookup failures fall back to passcode entry.
    }
  }

  Future<void> _unlockWithBiometrics({bool showErrors = true}) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final status = await ref.read(biometricStatusProvider.future);
      if (!status.enabled) {
        throw StateError('Enable biometrics in Settings before using it here.');
      }
      final localAuth = LocalAuthentication();
      if (!await localAuth.canCheckBiometrics ||
          !await localAuth.isDeviceSupported()) {
        throw StateError('Device biometrics are not available.');
      }
      final authenticated = await localAuth.authenticate(
        localizedReason: 'Unlock Transfa',
        biometricOnly: true,
      );
      if (!authenticated) return;

      // The local biometric unlock only gates the existing session. The
      // authenticated profile request confirms that the access/refresh token
      // is still valid before protected UI is exposed.
      final user = await ref.read(authRepositoryProvider).getProfile();
      ref.read(currentUserProvider.notifier).state = user;
      _completeUnlock();
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await ref.read(sessionStoreProvider).clear();
        ref.read(currentUserProvider.notifier).state = null;
        if (mounted) {
          context.go(Routes.welcomeHomePhone, extra: widget.phoneNumber);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Your session expired. Please log in again.'),
            ),
          );
        }
        return;
      }
      if (!mounted || !showErrors) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    } catch (error) {
      if (!mounted || !showErrors) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _completeUnlock() {
    final pending = ref.read(pendingAuthenticatedRouteProvider);
    final destination = unlockAppAndTakePendingRoute(ref);
    if (!mounted) return;
    if (widget.dismissOnUnlock && pending == null && context.canPop()) {
      context.pop();
      return;
    }
    context.go(destination);
  }

  Future<void> _tap(String d) async {
    if (_loading) return;
    setState(() {
      if (_code.length < 5) _code += d;
    });
    if (_code.length == 5) {
      setState(() => _loading = true);
      try {
        final repository = ref.read(authRepositoryProvider);
        final activeUser = ref.read(currentUserProvider);
        final phone = (activeUser?.phone ?? widget.phoneNumber)?.replaceAll(
          RegExp(r'\s'),
          '',
        );
        if (phone == null || phone.isEmpty) {
          throw StateError('Enter your registered phone number first.');
        }
        final user = await repository.login(phone, _code);
        ref.read(currentUserProvider.notifier).state = user;
        _completeUnlock();
      } catch (error) {
        if (!mounted) return;
        setState(() => _code = '');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }
  }

  void _back() {
    if (_loading) return;
    setState(() {
      if (_code.isNotEmpty) _code = _code.substring(0, _code.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return _LockscreenShell(
      header: Column(
        children: [
          SvgPicture.asset(
            Assets.locked,
            fit: BoxFit.contain,
            height: 28,
            width: 28,
          ),
          const SizedBox(height: 14),
          if (_loading)
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Unlocking',
                  style: AppTypography.heading.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w400,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const AnimatedDottedLoader(),
              ],
            )
          else
            Text(
              'Unlock with Your\nTransfa Passcode',
              textAlign: TextAlign.center,
              style: AppTypography.heading.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w400,
                fontSize: 22,
              ),
            ),
        ],
      ),
      length: 5,
      filled: _code.length,
      onKey: _tap,
      onBack: _back,
      busy: _loading,
      leftButton: _PillTextButton(
        label: 'Cancel',
        onTap: () =>
            context.go(Routes.welcomeHomePhone, extra: widget.phoneNumber),
      ),
      rightButton: _PillTextButton(
        label: 'Forgot Passcode',
        onTap: () => context.push(Routes.recoveryStartkey),
      ),
      onBiometric:
          ref
              .watch(biometricStatusProvider)
              .maybeWhen(data: (status) => status.enabled, orElse: () => false)
          ? () => _unlockWithBiometrics()
          : null,
    );
  }
}

class SecurityLockoutScreen extends StatefulWidget {
  const SecurityLockoutScreen({super.key});

  @override
  State<SecurityLockoutScreen> createState() => _SecurityLockoutState();
}

class _SecurityLockoutState extends State<SecurityLockoutScreen> {
  String _code = '';

  void _tap(String d) {
    setState(() {
      if (_code.length < 5) _code += d;
    });
    if (_code.length == 5) {
      Future.delayed(const Duration(milliseconds: 250), () {
        if (mounted) context.go(Routes.dashboard);
      });
    }
  }

  void _back() {
    setState(() {
      if (_code.isNotEmpty) _code = _code.substring(0, _code.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return _LockscreenShell(
      header: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(Assets.locked, width: 18, height: 18),
                const SizedBox(width: 8),
                Text(
                  'Security lockout after 1 try',
                  style: AppTypography.body.copyWith(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Unlock with Your\nTransfa Passcode',
            textAlign: TextAlign.center,
            style: AppTypography.heading.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w400,
              fontSize: 22,
            ),
          ),
        ],
      ),
      length: 5,
      filled: _code.length,
      onKey: _tap,
      onBack: _back,
      leftButton: _PillTextButton(label: 'Cancel', onTap: () => context.pop()),
      rightButton: _PillTextButton(
        label: 'Forgot Passcode',
        onTap: () => context.push(Routes.recoveryStartkey),
      ),
    );
  }
}

class PayPasscodeScreen extends StatefulWidget {
  const PayPasscodeScreen({super.key});

  @override
  State<PayPasscodeScreen> createState() => _PayPasscodeScreenState();
}

class _PayPasscodeScreenState extends State<PayPasscodeScreen> {
  String _code = '';

  void _tap(String d) {
    setState(() {
      if (_code.length < 5) _code += d;
    });
    if (_code.length == 5 && mounted) {
      Future.delayed(const Duration(milliseconds: 250), () {
        if (mounted) Navigator.of(context).pop(_code);
      });
    }
  }

  void _back() {
    setState(() {
      if (_code.isNotEmpty) _code = _code.substring(0, _code.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return WallpaperScaffold(
      darken: 0.55,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 80, 20, 28),
        child: Column(
          children: [
            SvgPicture.asset(
              Assets.locked,
              fit: BoxFit.contain,
              height: 28,
              width: 28,
            ),
            const SizedBox(height: 14),
            Text(
              'Enter Your Transfa\nPasscode to Pay',
              textAlign: TextAlign.center,
              style: AppTypography.heading.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w400,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 26),
            _Dots(length: 5, filled: _code.length),
            const SizedBox(height: 22),
            _PayKeypad(onTap: _tap, onBack: _back, showBack: _code.isNotEmpty),
            const Spacer(),
            Align(
              alignment: Alignment.centerLeft,
              child: _RedCancelPill(onTap: () => context.pop()),
            ),
          ],
        ),
      ),
    );
  }
}

class _PayKeypad extends StatelessWidget {
  final ValueChanged<String> onTap;
  final VoidCallback onBack;
  final bool showBack;
  const _PayKeypad({
    required this.onTap,
    required this.onBack,
    required this.showBack,
  });

  Widget _row(List<String> keys) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: keys
          .map((k) => KeypadButton(digit: k, onTap: () => onTap(k)))
          .toList(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _row(['1', '2', '3']),
        _row(['4', '5', '6']),
        _row(['7', '8', '9']),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              SizedBox(
                width: 78,
                height: 78,
                child: IconButton(
                  onPressed: () {
                    context.push(Routes.faceShotUnlock);
                  },
                  icon: SvgPicture.asset(
                    Assets.faceId,
                    width: 34,
                    height: 34,
                    colorFilter: const ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              KeypadButton(digit: '0', onTap: () => onTap('0')),
              SizedBox(
                width: 78,
                height: 78,
                child: showBack
                    ? Semantics(
                        button: true,
                        label: 'Delete passcode digit',
                        child: IconButton(
                          key: const Key('pay-delete'),
                          onPressed: onBack,
                          icon: SvgPicture.asset(
                            Assets.DeletePasscode,
                            width: 40,
                            height: 40,
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class FaceShotUnlockScreen extends ConsumerStatefulWidget {
  const FaceShotUnlockScreen({super.key, this.phoneNumber});

  final String? phoneNumber;

  @override
  ConsumerState<FaceShotUnlockScreen> createState() =>
      _FaceShotUnlockScreenState();
}

class _FaceShotUnlockScreenState extends ConsumerState<FaceShotUnlockScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();
  CameraController? _camera;
  Timer? _countdownTimer;
  bool _loading = true;
  bool _countdownEnabled = true;
  int _countdownSeconds = 5;
  int? _countdown;
  int _maxAttempts = 3;
  int _lockoutSeconds = 3600;
  int _failedAttempts = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_initialize);
  }

  Future<void> _initialize() async {
    final phone = widget.phoneNumber?.replaceAll(RegExp(r'\s'), '');
    if (phone == null || phone.isEmpty) {
      if (mounted) context.go(Routes.welcomeHomePhone);
      return;
    }
    try {
      final config = await ref
          .read(authRepositoryProvider)
          .getFaceUnlockConfig();
      if (!config.enabled) throw StateError('Face unlock is not available.');
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('No camera is available.');
      final front = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      try {
        await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
        await controller.setFocusMode(FocusMode.auto);
        await controller.setExposureMode(ExposureMode.auto);
      } on CameraException {
        // Some devices do not expose manual focus/exposure controls.
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _countdownEnabled = config.countdownEnabled;
        _countdownSeconds = config.countdownSeconds;
        _maxAttempts = config.maxAttempts;
        _lockoutSeconds = config.lockoutSeconds;
        _loading = false;
      });
      if (_countdownEnabled) _startCountdown();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = userFacingError(error);
      });
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _error = null;
      _countdown = _countdownSeconds;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      final remaining = (_countdown ?? 1) - 1;
      if (remaining <= 0) {
        timer.cancel();
        setState(() => _countdown = null);
        _capture();
      } else {
        setState(() => _countdown = remaining);
      }
    });
  }

  Future<void> _capture() async {
    if (_loading) return;
    final controller = _camera;
    final phone = widget.phoneNumber?.replaceAll(RegExp(r'\s'), '');
    if (controller == null ||
        !controller.value.isInitialized ||
        phone == null) {
      return;
    }
    _countdownTimer?.cancel();
    setState(() {
      _loading = true;
      _countdown = null;
      _error = null;
    });
    try {
      final image = await controller.takePicture();
      final bytes = await image.readAsBytes();
      final user = await ref
          .read(authRepositoryProvider)
          .faceUnlock(
            phoneNumber: phone,
            faceImageBase64: 'data:image/jpeg;base64,${base64Encode(bytes)}',
          );
      ref.read(currentUserProvider.notifier).state = user;
      final destination = unlockAppAndTakePendingRoute(ref);
      if (mounted) context.go(destination);
    } catch (error) {
      if (!mounted) return;
      final apiError = error is ApiException ? error : null;
      if (apiError?.code == 'FACE_UNLOCK_FAILED') _failedAttempts += 1;
      if (apiError?.code == 'FACE_UNLOCK_LOCKED') {
        _failedAttempts = _maxAttempts;
      }
      setState(() {
        _loading = false;
        _error = _failedAttempts >= _maxAttempts
            ? 'Face unlock is locked for ${_lockoutDurationLabel()} after '
                  '$_maxAttempts failed attempts.'
            : userFacingError(error);
      });
    }
  }

  String _lockoutDurationLabel() {
    if (_lockoutSeconds % 3600 == 0) {
      final hours = _lockoutSeconds ~/ 3600;
      return '$hours ${hours == 1 ? 'hour' : 'hours'}';
    }
    final minutes = (_lockoutSeconds / 60).ceil();
    return '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _camera?.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundAlt,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 80, 24, 28),
          child: Column(
            children: [
              const SizedBox(height: 16),
              SizedBox(
                width: 320,
                height: 320,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipOval(
                      child: Container(
                        width: 270,
                        height: 270,
                        color: const Color(0xFFE9E9E9),
                        child: _camera?.value.isInitialized == true
                            ? _FaceUnlockCameraPreview(controller: _camera!)
                            : const Center(
                                child: AnimatedDottedLoader(radius: 16),
                              ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _c,
                      builder: (_, _) => CustomPaint(
                        size: const Size(320, 320),
                        painter: _DottedRingPainter(progress: _c.value),
                      ),
                    ),
                    if (_countdown case final value?)
                      Container(
                        width: 86,
                        height: 86,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$value',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Welcome Home',
                style: AppTypography.subheading.copyWith(
                  color: const Color(0xFF8E8E93),
                  fontWeight: FontWeight.w500,
                  fontSize: 21,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Unlock with your face',
                style: AppTypography.displayMedium.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 26,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(color: AppColors.primary),
                ),
              ],
              const Spacer(),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: PillButton(
                  label: _error == null ? 'Continue with Transfa' : 'Try Again',
                  variant: PillVariant.dark,
                  leading: const TransfaMark(size: 22, white: true),
                  loading: _loading,
                  onPressed: _failedAttempts >= _maxAttempts
                      ? null
                      : () {
                          if (_countdownEnabled) {
                            _startCountdown();
                          } else {
                            _capture();
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaceUnlockCameraPreview extends StatelessWidget {
  const _FaceUnlockCameraPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final previewSize = controller.value.previewSize;
    if (previewSize == null) return const SizedBox.shrink();
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: previewSize.height,
        height: previewSize.width,
        child: CameraPreview(controller),
      ),
    );
  }
}

class _DottedRingPainter extends CustomPainter {
  final double progress;
  _DottedRingPainter({required this.progress});

  static const _colors = [
    AppColors.success,
    Color(0xFFFF9F0A),
    Color(0xFFFF375F),
    Color(0xFFAF52DE),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 8;
    const total = 40;
    final dotPaint = Paint()..color = const Color(0xFFDFDFDF);
    final anchorIdx = [
      (5 + (progress * 0.5 * total).round()) % total,
      (15 + (progress * 0.5 * total).round()) % total,
      (25 + (progress * 0.5 * total).round()) % total,
      (35 + (progress * 0.5 * total).round()) % total,
    ];
    for (var i = 0; i < total; i++) {
      final angle = -pi / 2 + (i / total) * 2 * pi;
      final dotCenter = Offset(c.dx + r * cos(angle), c.dy + r * sin(angle));
      final anchor = anchorIdx.indexOf(i);
      if (anchor >= 0) {
        final p = Paint()..color = _colors[anchor];
        canvas.drawCircle(dotCenter, 7, p);
      } else {
        canvas.drawCircle(dotCenter, 5, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DottedRingPainter old) =>
      old.progress != progress;
}

class WelcomeHomePhoneScreen extends ConsumerStatefulWidget {
  const WelcomeHomePhoneScreen({super.key, this.initialPhone});

  final String? initialPhone;

  @override
  ConsumerState<WelcomeHomePhoneScreen> createState() =>
      _WelcomeHomePhoneScreenState();
}

class _WelcomeHomePhoneScreenState
    extends ConsumerState<WelcomeHomePhoneScreen> {
  late final TextEditingController _phone;
  bool _biometricLoading = false;

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController(text: _localPhone(widget.initialPhone));
  }

  String _localPhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length == 13 && digits.startsWith('234')) {
      return '0${digits.substring(3)}';
    }
    return digits;
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _unlockWithDeviceBiometrics() async {
    if (_biometricLoading) return;
    setState(() => _biometricLoading = true);
    try {
      final localAuth = LocalAuthentication();
      if (!await localAuth.canCheckBiometrics ||
          !await localAuth.isDeviceSupported()) {
        throw StateError('Device biometrics are not available.');
      }

      final authenticated = await localAuth.authenticate(
        localizedReason: 'Unlock Transfa',
        biometricOnly: true,
      );
      if (!authenticated) return;

      // The API verifies that this device was enabled in Transfa Settings and
      // issues a fresh session only after the device biometric succeeds.
      final user = await ref
          .read(deviceFeaturesRepositoryProvider)
          .biometricLogin(await DeviceIdentity().getOrCreate());
      ref.read(currentUserProvider.notifier).state = user;
      final destination = unlockAppAndTakePendingRoute(ref);
      if (mounted) context.go(destination);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    } finally {
      if (mounted) setState(() => _biometricLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = _phone.text.replaceAll(RegExp(r'\s'), '');
    final validPhone = phone.length >= 10;
    return Scaffold(
      backgroundColor: const Color(0xFFECECEC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: _GlassWrapper(
                  child: Column(
                    children: [
                      Image.asset(Assets.welcomeHome, width: 72, height: 72),
                      const SizedBox(height: 4),
                      Text(
                        'Welcome Home',
                        style: AppTypography.subheading.copyWith(
                          color: const Color(0xFF8E8E93),
                          fontWeight: FontWeight.w500,
                          fontSize: 21,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Unlock with your phone',
                        style: AppTypography.displayMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 21,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _GlassWrapper(
                child: Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(height: 35),
                        Padding(
                          padding: EdgeInsets.fromLTRB(10, 0, 0, 0),
                          child: SizedBox(
                            width: 32,
                            height: 26,
                            child: SvgPicture.asset(
                              Assets.Nigerian_Flag,
                              width: 40,
                              height: 30,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Nigeria',
                          style: AppTypography.subheading.copyWith(
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _PhoneField(
                      controller: _phone,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 18),
                    _RedLockPill(
                      label: 'Transfa Passcode',
                      onTap: validPhone
                          ? () => context.push(
                              Routes.unlockPasscode,
                              extra: phone,
                            )
                          : () {},
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _BottomSquare(
                    label: 'New\nTransfa',
                    onTap: () => context.push(Routes.onboarding),
                    child: SvgPicture.asset(
                      Assets.logoChromatic,
                      width: 30,
                      height: 30,
                    ),
                  ),
                  const SizedBox(width: 18),
                  _BottomSquare(
                    label: 'Unlock Transfa',
                    onTap: validPhone
                        ? () =>
                              context.push(Routes.faceShotUnlock, extra: phone)
                        : () {},
                    child: SvgPicture.asset(
                      Assets.faceId,
                      width: 30,
                      height: 30,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassWrapper extends StatelessWidget {
  final Widget child;
  const _GlassWrapper({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 236, 236, 236),
        borderRadius: BorderRadius.circular(35),
        border: Border.all(color: const Color(0xFFE0E0E0), width: 0.6),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.6),
            blurRadius: 12,
            offset: const Offset(-6, -6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(8, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _PhoneField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  const _PhoneField({required this.controller, this.onChanged});

  String _formatPhoneNumber(String value) {
    final digits = value.replaceAll(RegExp(r'\s'), '');
    if (digits.isEmpty) return '';
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length && i < 11; i++) {
      if (i == 4 || i == 8) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 241, 241, 241),
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            child: SvgPicture.asset(Assets.phoneRound, width: 30, height: 30),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 15.0),
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(11),
                  _PhoneInputFormatter(),
                ],
                style: AppTypography.subheading.copyWith(fontSize: 17),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText: 'example: 07032084888',
                  hintStyle: AppTypography.body.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 16,
                  ),
                ),
                onChanged: (value) {
                  final formatted = _formatPhoneNumber(value);
                  if (formatted != value) {
                    controller.value = TextEditingValue(
                      text: formatted,
                      selection: TextSelection.collapsed(
                        offset: formatted.length,
                      ),
                    );
                  }
                  onChanged?.call(controller.text);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\s'), '');
    if (digits.length > 11) {
      final truncated = digits.substring(0, 11);
      return TextEditingValue(
        text: truncated,
        selection: TextSelection.collapsed(offset: truncated.length),
      );
    }
    return newValue;
  }
}

class _RedLockPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _RedLockPill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF4466), Color(0xFFF41E42)],
          ),
          borderRadius: BorderRadius.circular(40),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(Assets.locked, width: 20, height: 20),
            const SizedBox(width: 10),
            Text(
              label,
              style: AppTypography.subheading.copyWith(
                color: Colors.white,
                fontSize: 17,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomSquare extends StatelessWidget {
  final Widget child;
  final String label;
  final VoidCallback onTap;
  const _BottomSquare({
    required this.child,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        height: 124,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 240, 240, 240),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFFFFFFF), width: 0.6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            child,
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

class ForgotPasscodeScreen extends ConsumerStatefulWidget {
  const ForgotPasscodeScreen({super.key});

  @override
  ConsumerState<ForgotPasscodeScreen> createState() =>
      _ForgotPasscodeScreenState();
}

class _ForgotPasscodeScreenState extends ConsumerState<ForgotPasscodeScreen> {
  final _phone = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  String _formatPhoneNumber(String value) {
    final digits = value.replaceAll(RegExp(r'\s'), '');
    if (digits.isEmpty) return '';
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length && i < 11; i++) {
      if (i == 4 || i == 8) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  Future<void> _continue() async {
    if (_loading) return;
    final phone = _phone.text.replaceAll(RegExp(r'\s'), '');
    setState(() => _loading = true);
    try {
      final challenge = await ref
          .read(authRepositoryProvider)
          .requestPasscodeReset(phone);
      if (!mounted) return;
      context.push(
        Routes.recoveryStartkey,
        extra: RecoveryStartkeyArgs(
          phoneNumber: challenge.phoneNumber,
          otpReference: challenge.otpReference,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canContinue = _phone.text.replaceAll(RegExp(r'\s'), '').length >= 10;

    return Scaffold(
      backgroundColor: const Color(0xFFECECEC),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 58, 20, 28),
          children: [
            _GlassWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SvgPicture.asset(Assets.allPasscodes, width: 60, height: 60),
                  const SizedBox(height: 18),
                  Text(
                    'Forgot Passcode',
                    style: AppTypography.displayMedium.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Verify your phone number to get a\nNew Transfa Passcode.',
                    style: AppTypography.body.copyWith(fontSize: 17),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _GlassWrapper(
              child: Column(
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 32,
                        height: 16,
                        child: SvgPicture.asset(
                          Assets.Nigerian_Flag,
                          width: 40,
                          height: 30,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Nigeria',
                        style: AppTypography.subheading.copyWith(fontSize: 17),
                      ),
                      const Spacer(),
                      SvgPicture.asset(
                        Assets.locationAlt,
                        width: 20,
                        height: 30,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 60,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 25,
                          height: 25,
                          alignment: Alignment.center,
                          child: SvgPicture.asset(
                            Assets.phoneRound,
                            width: 25,
                            height: 25,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(11),
                              _PhoneInputFormatter(),
                            ],
                            onChanged: (value) {
                              final formatted = _formatPhoneNumber(value);
                              if (formatted != value) {
                                _phone.value = TextEditingValue(
                                  text: formatted,
                                  selection: TextSelection.collapsed(
                                    offset: formatted.length,
                                  ),
                                );
                              }
                              setState(() {});
                            },
                            style: AppTypography.subheading.copyWith(
                              fontSize: 20,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Phone number',
                              hintStyle: AppTypography.subheading.copyWith(
                                color: const Color(0xFFBDBDBD),
                                fontSize: 18,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        Container(
                          width: 26,
                          height: 26,
                          child: SvgPicture.asset(
                            Assets.ContinueRed,
                            height: 26,
                            width: 26,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => context.pop(),
                          child: Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Cancel',
                              style: AppTypography.subheading.copyWith(
                                fontSize: 20,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Opacity(
                          opacity: canContinue ? 1 : 0.45,
                          child: GestureDetector(
                            onTap: canContinue && !_loading ? _continue : null,
                            child: Container(
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFF7088),
                                    Color(0xFFF41E42),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(32),
                              ),
                              alignment: Alignment.center,
                              child: _loading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: AnimatedDottedLoader(),
                                    )
                                  : Text(
                                      'Continue',
                                      style: AppTypography.subheading.copyWith(
                                        color: Colors.white,
                                        fontSize: 20,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RecoveryStartkeyArgs {
  const RecoveryStartkeyArgs({
    required this.phoneNumber,
    required this.otpReference,
  });

  final String phoneNumber;
  final String otpReference;
}

class RecoveryStartkeyScreen extends ConsumerStatefulWidget {
  const RecoveryStartkeyScreen({super.key, required this.args});

  final RecoveryStartkeyArgs args;

  @override
  ConsumerState<RecoveryStartkeyScreen> createState() =>
      _RecoveryStartkeyScreenState();
}

class _RecoveryStartkeyScreenState
    extends ConsumerState<RecoveryStartkeyScreen> {
  final _otp = TextEditingController();
  final _focus = FocusNode();
  late String _otpReference = widget.args.otpReference;
  bool _loading = false;
  bool _isVerifying = false;

  @override
  void dispose() {
    _otp.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_loading || _isVerifying || _otp.text.length != 6) return;
    setState(() {
      _loading = true;
      _isVerifying = true;
    });
    try {
      final resetToken = await ref
          .read(authRepositoryProvider)
          .verifyPasscodeReset(
            phoneNumber: widget.args.phoneNumber,
            otp: _otp.text,
            otpReference: _otpReference,
          );
      if (!mounted) return;
      context.push(
        Routes.createPin,
        extra: CreatePinRecoveryArgs(
          phoneNumber: widget.args.phoneNumber,
          resetToken: resetToken,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _otp.clear();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _resend() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final challenge = await ref
          .read(authRepositoryProvider)
          .requestPasscodeReset(widget.args.phoneNumber);
      _otpReference = challenge.otpReference;
      _otp.clear();
      if (mounted) {
        _focus.requestFocus();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A new Startkey has been sent.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECECEC),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          children: [
            _GlassWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SvgPicture.asset(Assets.allPasscodes, width: 60, height: 60),
                  const SizedBox(height: 18),
                  Text(
                    'Verify Your Startkey',
                    style: AppTypography.displayMedium.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Transfa sent your Startkey to your\nphone: ${widget.args.phoneNumber}.',
                    style: AppTypography.body.copyWith(fontSize: 17),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _GlassWrapper(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isVerifying
                            ? 'Verifying your Startkey…'
                            : 'Enter the Startkey here',
                        style: AppTypography.subheading.copyWith(fontSize: 17),
                      ),
                      const SizedBox(width: 10),
                      const SizedBox(
                        width: 26,
                        height: 26,
                        child: AnimatedDottedLoader(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 42),
                  if (_isVerifying)
                    const SizedBox(
                      height: 48,
                      child: Center(
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: AnimatedDottedLoader(),
                        ),
                      ),
                    )
                  else ...[
                    Opacity(
                      opacity: 0.01,
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: TextField(
                          controller: _otp,
                          focusNode: _focus,
                          autofocus: true,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          onChanged: (value) {
                            setState(() {});
                            if (value.length == 6) _verify();
                          },
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _focus.requestFocus,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(6, (index) {
                            final value = index < _otp.text.length
                                ? _otp.text[index]
                                : '';
                            return SizedBox(
                              width: 34,
                              child: Column(
                                children: [
                                  Text(
                                    value,
                                    style: AppTypography.heading.copyWith(
                                      fontSize: 24,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: 30,
                                    height: 3,
                                    color: Colors.black,
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                ],
              ),
            ),
            const SizedBox(height: 100),
            Padding(
              padding: EdgeInsets.fromLTRB(30, 0, 30, 0),
              child: _GlassWrapper(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Missing the Key?',
                      style: AppTypography.subheading.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 14),
                    AsyncActionButton(
                      onPressed: _resend,
                      loadingChild: const SizedBox(
                        height: 24,
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: AnimatedDottedLoader(),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          SvgPicture.asset(
                            Assets.memoReady,
                            width: 20,
                            height: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Send New Startkey',
                            style: AppTypography.subheading.copyWith(
                              color: const Color(0xFFF41E42),
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: () => context.pop(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              Assets.checks,
                              width: 20,
                              height: 20,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Cancel',
                              style: AppTypography.subheading.copyWith(
                                color: const Color(0xFFF41E42),
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
