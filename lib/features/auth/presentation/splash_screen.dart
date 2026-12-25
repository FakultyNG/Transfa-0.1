import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:transfa/shared/widgets/animated_dotted_loader.dart';

import '../../../core/router/routes.dart';
import '../../../core/security/app_lock_state.dart'; // ← ADD THIS
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/transfa_logo.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  String? _error;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    setState(() => _error = null);
    try {
      final user = await ref
          .read(sessionRestorationProvider.future)
          .timeout(const Duration(seconds: 4));
      if (!mounted) return;
      if (user != null) {
        ref.read(currentUserProvider.notifier).state = user;

        // ── NEW: restore the last non-auth route the user was on ──
        final lastRoute = await ref.read(sessionStoreProvider).readLastRoute();
        if (lastRoute != null && lastRoute.isNotEmpty) {
          ref.read(pendingAuthenticatedRouteProvider.notifier).state =
              lastRoute;
        }

        context.go(Routes.unlockPasscode, extra: user.phone);
      } else {
        final sessionStore = ref.read(sessionStoreProvider);
        final knownPhone = await sessionStore.readLastPhoneNumber();
        final completedOnboarding = await sessionStore.hasCompletedOnboarding();
        if (!mounted) return;
        final returningCustomer =
            completedOnboarding || (knownPhone?.isNotEmpty ?? false);
        context.go(
          returningCustomer ? Routes.welcomeHomePhone : Routes.welcomeIntro,
          extra: knownPhone,
        );
      }
    } catch (error) {
      if (!mounted) return;
      final store = ref.read(sessionStoreProvider);
      final phone = await store.readLastPhoneNumber();
      final completedOnboarding = await store.hasCompletedOnboarding();
      if (!mounted) return;
      if (completedOnboarding || (phone?.isNotEmpty ?? false)) {
        context.go(Routes.welcomeHomePhone, extra: phone);
      } else {
        setState(() => _error = userFacingError(error));
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundAlt,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: CurvedAnimation(
                parent: _controller,
                curve: Curves.easeOut,
              ),
              child: ScaleTransition(
                scale: Tween(begin: 0.88, end: 1.0).animate(
                  CurvedAnimation(
                    parent: _controller,
                    curve: Curves.easeOutBack,
                  ),
                ),
                child: const TransfaLogo(size: 240),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _restore,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: AnimatedDottedLoader(),
              ),
          ],
        ),
      ),
    );
  }
}
