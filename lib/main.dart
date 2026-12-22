import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app.dart';
import 'core/security/user_snapshot.dart';
import 'data/notifications/push_notification_service.dart';
import 'data/repositories/repositories.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Push notifications are optional at startup. A missing or stale Firebase
  // plist must not prevent the wallet from opening in a TestFlight build.
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (error) {
    debugPrint('Firebase startup initialization skipped: $error');
  }

  await Connectivity().checkConnectivity();

  // Hydrate the user snapshot before the first frame so the app never
  // briefly flashes a logged-out state after a cold start.
  final snapshot = await readUserSnapshot();

  await Future.delayed(const Duration(milliseconds: 50));

  runApp(
    ProviderScope(
      overrides: [
        if (snapshot != null)
          currentUserProvider.overrideWith((ref) => snapshot),
      ],
      child: const TransfaApp(),
    ),
  );
}
