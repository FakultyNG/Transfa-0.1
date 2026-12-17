import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:transfa/data/repositories/repositories.dart';

import '../../data/api/session_store.dart';

/// Reads the persisted last route. Invalidate this to force a re-read.
final lastRouteProvider = FutureProvider<String?>((ref) async {
  final store = ref.watch(sessionStoreProvider);
  return store.readLastRoute();
});

/// Attach to a GoRouter via `refreshListenable` or by calling [attach].
/// Whenever the router's location changes, save it — unless it's a screen
/// the user shouldn't land on after a kill (splash, unlock, KYC auth).
class RoutePersistence {
  RoutePersistence(this._router, this._store);

  final GoRouter _router;
  final SessionStore _store;

  static const _ephemeralPrefixes = <String>[
    '/', // splash
    '/welcome', // welcome / onboarding
    '/onboarding',
    '/welcome-intro',
    '/unlock/', // passcode / face unlock
    '/register',
    '/login',
    '/verify-startkey',
    '/create-pin',
    '/identity/photo-id',
    '/identity/verify-nin',
    '/identity/add-bvn',
    '/identity/add-nin',
    '/identity/verify-bvn',
    '/identity/unsupported',
    '/identity/photo-id-guide',
    '/identity/location',
  ];

  bool _isEphemeral(String path) {
    if (path == '/') return true;
    for (final prefix in _ephemeralPrefixes) {
      if (prefix.isNotEmpty && path.startsWith(prefix)) return true;
    }
    return false;
  }

  void attach() {
    _router.routerDelegate.addListener(_onLocationChanged);
  }

  void detach() {
    _router.routerDelegate.removeListener(_onLocationChanged);
  }

  void _onLocationChanged() {
    final uri = _router.routerDelegate.currentConfiguration.uri;
    final path = uri.path;
    // Skip ephemeral/auth routes — they're not worth restoring.
    if (_isEphemeral(path)) return;
    // Save the full path + query, so `/transfer/details?amount=5000` comes
    // back intact after a cold start.
    final full = uri.query.isEmpty ? path : '$path?${uri.query}';
    // Fire-and-forget — the write is tiny and we don't want to block the
    // navigation frame.
    _store.saveLastRoute(full);
  }
}
