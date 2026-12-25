import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image/image.dart' as image_lib;
import 'package:go_router/go_router.dart';
import 'package:transfa/features/pop-ups/transfaAccountFound_popup.dart';
import 'package:transfa/shared/widgets/animated_dotted_loader.dart';

import '../../core/constants/assets.dart';
import '../../core/router/routes.dart';
import '../../core/utils/error_messages.dart';
import '../../data/models/transaction.dart';
import '../../data/repositories/repositories.dart';
import '../transfers/presentation/transfer_state.dart';
import '../../data/models/device_features.dart';

enum _CashDropMode { receive, pay }

class CashDropScreen extends ConsumerStatefulWidget {
  const CashDropScreen({super.key});

  @override
  ConsumerState<CashDropScreen> createState() => _CashDropScreenState();
}

class _CashDropScreenState extends ConsumerState<CashDropScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  )..forward();
  late final Animation<Offset> _slideAnimation =
      Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero).animate(
        CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
      );
  late final Animation<double> _fadeAnimation = Tween<double>(
    begin: 0,
    end: 1,
  ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

  bool _loading = false;
  bool _initializingCamera = false;
  _CashDropMode _mode = _CashDropMode.receive;
  CameraController? _cameraController;
  Timer? _autoScanTimer;
  Timer? _focusTimer;
  bool _scanInFlight = false;
  Uint8List? _capturedImage;
  String? _scanHint;

  @override
  void dispose() {
    _autoScanTimer?.cancel();
    _focusTimer?.cancel();
    _cameraController?.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _startCamera() async {
    if (_cameraController?.value.isInitialized == true || _initializingCamera) {
      return;
    }
    setState(() => _initializingCamera = true);
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError('No camera is available on this device.');
      }
      final selected = cameras.where(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );
      final controller = CameraController(
        selected.isNotEmpty ? selected.first : cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      // Let iOS/Android settle focus and exposure on the CashDrop image before
      // the first automatic snapshot. These calls are best-effort because a
      // few camera devices do not expose manual focus/exposure points.
      try {
        await controller.setFocusMode(FocusMode.auto);
        await controller.setExposureMode(ExposureMode.auto);
        await controller.setFocusPoint(const Offset(0.5, 0.5));
        await controller.setExposurePoint(const Offset(0.5, 0.5));
      } catch (_) {
        // The preview can still capture successfully with device defaults.
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted || _mode != _CashDropMode.pay) {
        await controller.dispose();
        return;
      }
      setState(() => _cameraController = controller);
      _startFocusAssist(controller);
      _scheduleAutomaticScan();
    } catch (error) {
      _message(userFacingError(error));
    } finally {
      if (mounted) setState(() => _initializingCamera = false);
    }
  }

  Future<void> _stopCamera() async {
    _autoScanTimer?.cancel();
    _autoScanTimer = null;
    _focusTimer?.cancel();
    _focusTimer = null;
    final controller = _cameraController;
    _cameraController = null;
    if (mounted) setState(() {});
    await controller?.dispose();
  }

  void _startFocusAssist(CameraController controller) {
    _focusTimer?.cancel();
    _focusTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) async {
      if (!mounted ||
          _mode != _CashDropMode.pay ||
          !controller.value.isInitialized) {
        return;
      }
      try {
        await controller.setFocusMode(FocusMode.auto);
        await controller.setFocusPoint(const Offset(0.5, 0.5));
        await controller.setExposureMode(ExposureMode.auto);
        await controller.setExposurePoint(const Offset(0.5, 0.5));
      } catch (_) {
        // Some devices do not allow focus/exposure changes while recording.
      }
    });
  }

  Future<void> _selectReceive() async {
    if (_mode != _CashDropMode.receive) {
      setState(() => _mode = _CashDropMode.receive);
    }
    await _stopCamera();
    final status = ref.read(cashDropStatusProvider).valueOrNull;
    if (status?.enabled != true) await _setEnabled(true);
  }

  Future<void> _selectPay() async {
    if (_mode != _CashDropMode.pay) {
      setState(() => _mode = _CashDropMode.pay);
    }
    await _startCamera();
    _scheduleAutomaticScan();
  }

  void _scheduleAutomaticScan() {
    if (!mounted || _mode != _CashDropMode.pay) return;
    if (_cameraController?.value.isInitialized != true) return;
    _autoScanTimer?.cancel();
    _autoScanTimer = Timer.periodic(const Duration(milliseconds: 2800), (_) {
      _scan(automatic: true);
    });
  }

  Future<void> _setEnabled(bool enabled) async {
    final config = await ref.read(cashDropConfigProvider.future);
    if (!config.featureEnabled) {
      _message('CashDrop is not available yet.');
      return;
    }
    setState(() => _loading = true);
    try {
      final repository = ref.read(deviceFeaturesRepositoryProvider);
      if (enabled) {
        await repository.registerCashDrop();
      } else {
        await repository.disableCashDrop();
      }
      ref.invalidate(cashDropStatusProvider);
    } catch (error) {
      _message(userFacingError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _scan({bool automatic = false}) async {
    if (_scanInFlight || _capturedImage != null) return;
    final config = await ref.read(cashDropConfigProvider.future);
    if (!config.featureEnabled) {
      if (!automatic) _message('CashDrop is not available yet.');
      return;
    }
    if (_mode != _CashDropMode.pay) {
      await _selectPay();
      return;
    }
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      if (!automatic) await _startCamera();
      return;
    }

    _autoScanTimer?.cancel();
    _autoScanTimer = null;
    _scanInFlight = true;
    if (mounted) {
      setState(() {
        _loading = true;
        _scanHint = 'Hold steady. Capturing…';
      });
    }
    CashDropMatch? match;
    String? errorMessage;

    try {
      // Always match against the actual snapshot, never the preview frame.
      final snapshot = await controller.takePicture();
      final bytes = await snapshot.readAsBytes();
      if (!_isUsableSnapshot(bytes)) {
        throw const _CashDropCaptureException(
          'Move slightly farther away and reduce reflections.',
        );
      }
      if (!mounted) return;
      setState(() {
        _capturedImage = bytes;
        _loading = false;
        _scanHint = 'Captured. Checking CashDrop…';
      });
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted || _capturedImage == null) return;
      setState(() {
        _loading = true;
        _scanHint = 'Matching CashDrop…';
      });
      match = await ref
          .read(deviceFeaturesRepositoryProvider)
          .resolveCashDrop('data:image/jpeg;base64,${base64Encode(bytes)}');
    } catch (e) {
      errorMessage = e is _CashDropCaptureException
          ? e.message
          : userFacingError(e);
    } finally {
      _scanInFlight = false;
      if (mounted) {
        setState(() {
          _loading = false;
          _capturedImage = null;
        });
      }
    }

    if (!mounted) return;
    if (match == null) {
      setState(
        () => _scanHint = errorMessage ?? 'No CashDrop found. Try again.',
      );
      _scheduleAutomaticScan();
      return;
    }
    setState(() => _scanHint = null);
    _autoScanTimer?.cancel();
    _autoScanTimer = null;
    Navigator.of(context).pop();

    final user = ref.read(currentUserProvider);
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogContext) => TransfaAccountFoundPopup(
        userName: match?.displayName ?? user?.fullName ?? 'Transfa User',
        userImageUrl: match?.profileImageUrl ?? user?.avatarUrl ?? Assets.magic,
        errorMessage: errorMessage,
        onSaveToTransfa: () {
          if (!mounted) return;
          if (match == null) {
            _message('Scan failed — nothing to save.');
            return;
          }
          _message('${match.displayName} saved to Transfa.');
        },
        onTransfaCashDrop: () {
          if (match == null) return;
          ref.read(transferDraftProvider.notifier).state = TransferDraft(
            currency: TxCurrency.ngn,
            recipientName: match.displayName,
            recipientAccount: match.phoneNumber,
            bankName: 'CashDrop',
            memo: 'CashDrop payment',
            isCashDropTransfer: true,
          );
          if (mounted) context.push(Routes.amount);
        },
        onTryAgain: () {
          if (!mounted) return;
          showDialog<void>(
            context: context,
            barrierDismissible: true,
            barrierColor: Colors.transparent,
            builder: (_) => const CashDropScreen(),
          );
        },
      ),
    );

    if (errorMessage != null && mounted) {
      _message(errorMessage);
    }
  }

  bool _isUsableSnapshot(Uint8List bytes) {
    final decoded = image_lib.decodeImage(bytes);
    if (decoded == null || decoded.width < 240 || decoded.height < 240) {
      return false;
    }
    var samples = 0;
    var glareSamples = 0;
    var edgeDifference = 0.0;
    final step = (decoded.width / 80).ceil().clamp(4, 16);
    for (var y = step; y < decoded.height - step; y += step) {
      for (var x = step; x < decoded.width - step; x += step) {
        final pixel = decoded.getPixel(x, y);
        final right = decoded.getPixel(x + step, y);
        final below = decoded.getPixel(x, y + step);
        final luminance = _luma(pixel.r, pixel.g, pixel.b);
        if (luminance > 248) glareSamples++;
        edgeDifference +=
            (_luma(pixel.r, pixel.g, pixel.b) -
                    _luma(right.r, right.g, right.b))
                .abs();
        edgeDifference +=
            (_luma(pixel.r, pixel.g, pixel.b) -
                    _luma(below.r, below.g, below.b))
                .abs();
        samples++;
      }
    }
    if (samples == 0) return false;
    return glareSamples / samples < 0.72 &&
        edgeDifference / (samples * 2) > 2.5;
  }

  double _luma(num red, num green, num blue) =>
      0.2126 * red + 0.7152 * green + 0.0722 * blue;

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(cashDropConfigProvider);
    final status = ref.watch(cashDropStatusProvider);
    final user = ref.watch(currentUserProvider);
    final cashDrop = status.asData?.value;
    final profileUrl = cashDrop?.profileImageUrl ?? user?.avatarUrl;
    final error = config.hasError
        ? userFacingError(config.error!)
        : status.hasError
        ? userFacingError(status.error!)
        : null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _CashDropFace(
                    profileUrl: profileUrl,
                    capturedImage: _capturedImage,
                    cameraController: _mode == _CashDropMode.pay
                        ? _cameraController
                        : null,
                    cameraLoading:
                        _mode == _CashDropMode.pay && _initializingCamera,
                  ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: _mode == _CashDropMode.pay
                              ? [
                                  Colors.white.withValues(alpha: 0.08),
                                  Colors.black.withValues(alpha: 0.72),
                                  Colors.black.withValues(alpha: 0.96),
                                ]
                              : [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.12),
                                  Colors.black.withValues(alpha: 0.78),
                                ],
                          stops: const [0.42, 0.72, 1],
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _CashDropPageDot(
                                active: _mode == _CashDropMode.receive,
                              ),
                              const SizedBox(width: 18),
                              _CashDropPageDot(
                                active: _mode == _CashDropMode.pay,
                              ),
                            ],
                          ),
                          Column(
                            children: [
                              Text(
                                _mode == _CashDropMode.receive
                                    ? (user?.fullName ?? 'Transfa')
                                    : 'CashDrop',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Arial Rounded MT Bold',
                                  fontSize: 42,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: Text(
                                  _scanHint ??
                                      error ??
                                      (_mode == _CashDropMode.receive
                                          ? 'Get paid with your face.'
                                          : 'Paying someone?\nTry holding this Transfa over another Transfa.'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Roboto',
                                    fontSize: 22,
                                    height: 1.35,
                                    fontWeight: FontWeight.w700,
                                    color: error == null
                                        ? Colors.white
                                        : const Color(0xFFFF9F9F),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  GestureDetector(
                                    onTap: () => context.go(Routes.dashboard),
                                    child: Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFFC30F),
                                            Color(0xFF9747FF),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(40),
                                      ),
                                      alignment: Alignment.center,
                                      child: SvgPicture.asset(
                                        Assets.home,
                                        width: 32,
                                        height: 32,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 178,
                                    height: 64,
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.38,
                                      ),
                                      borderRadius: BorderRadius.circular(40),
                                    ),
                                    child: Row(
                                      children: [
                                        _CashDropControl(
                                          active:
                                              _mode == _CashDropMode.receive,
                                          enabled: !_loading,
                                          onTap: _selectReceive,
                                          child: SvgPicture.asset(
                                            Assets.arrowDownWhite,
                                            width: 22,
                                            height: 26,
                                          ),
                                        ),
                                        _CashDropControl(
                                          active: _mode == _CashDropMode.pay,
                                          enabled: !_loading,
                                          onTap: _mode == _CashDropMode.pay
                                              ? _scan
                                              : _selectPay,
                                          child: SvgPicture.asset(
                                            Assets.cashDrop,
                                            width: 34,
                                            height: 34,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (_loading ||
                                  config.isLoading ||
                                  status.isLoading) ...[
                                const SizedBox(height: 18),
                                const LinearProgressIndicator(
                                  color: Color(0xFF4EE659),
                                ),
                              ],
                            ],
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
    );
  }
}

class _CashDropFace extends StatelessWidget {
  const _CashDropFace({
    this.profileUrl,
    this.capturedImage,
    this.cameraController,
    this.cameraLoading = false,
  });

  final String? profileUrl;
  final Uint8List? capturedImage;
  final CameraController? cameraController;
  final bool cameraLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(38),
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF00BCF6), Color(0xFF006EFF)],
                ),
              ),
              child: capturedImage != null
                  ? Image.memory(capturedImage!, fit: BoxFit.cover)
                  : cameraController?.value.isInitialized == true
                  ? _CashDropCameraPreview(controller: cameraController!)
                  : cameraLoading
                  ? const Center(
                      child: AnimatedDottedLoader(),
                    )
                  : profileUrl == null || profileUrl!.isEmpty
                  ? const Icon(
                      Icons.person_rounded,
                      color: Colors.white,
                      size: 96,
                    )
                  : Image.network(
                      profileUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.person_rounded,
                        color: Colors.white,
                        size: 96,
                      ),
                    ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: capturedImage != null
                        ? const Color(0xFF4EE659)
                        : Colors.white.withValues(alpha: 0.65),
                    width: 3,
                  ),
                  borderRadius: BorderRadius.circular(38),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CashDropCameraPreview extends StatelessWidget {
  const _CashDropCameraPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final previewSize = controller.value.previewSize;
    if (previewSize == null) return const SizedBox.shrink();

    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: previewSize.height,
        height: previewSize.width,
        child: CameraPreview(controller),
      ),
    );
  }
}

class _CashDropCaptureException implements Exception {
  const _CashDropCaptureException(this.message);

  final String message;
}

class _CashDropPageDot extends StatelessWidget {
  const _CashDropPageDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? const Color(0xFF36D94A) : const Color(0xFFB9B9BE),
      ),
    );
  }
}

class _CashDropControl extends StatelessWidget {
  const _CashDropControl({
    required this.active,
    required this.enabled,
    required this.onTap,
    required this.child,
  });

  final bool active;
  final bool enabled;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 42,
          decoration: BoxDecoration(
            gradient: active
                ? const LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xFF4EE659), Color(0xFF4EE659)],
                  )
                : null,
            borderRadius: BorderRadius.circular(35),
            color: active ? null : Colors.transparent,
          ),
          alignment: Alignment.center,
          foregroundDecoration: enabled
              ? null
              : BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(35),
                ),
          child: child,
        ),
      ),
    );
  }
}
