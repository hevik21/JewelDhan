import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'home_shell.dart';

// Saves this phone's Firebase token for the logged-in retailer so the server can send push notifications.
class PushService {
  static StreamSubscription<AuthState>? _auth;
  static StreamSubscription<String>? _refresh;

  static StreamSubscription<RemoteMessage>? _opened;

  // Retailer tapped a notification: open the Requests tab and reload it
  static void _openRequests() {
    homeTab.value = 2;
    requestsRefresh.value++;
  }

  // "New items from a seller you follow" opens Browse; everything else opens Requests
  static void _handleTap(RemoteMessage m) {
    if (m.data['type'] == 'new_items') {
      homeTab.value = 0;
    } else {
      _openRequests();
    }
  }

  static void say(String m) => debugPrint('PUSH $m');

  static Future<void> start() async {
    final fm = FirebaseMessaging.instance;
    // Android 13+ asks the user here; older Android allows by default
    final perm = await fm.requestPermission();
    say('permission ${perm.authorizationStatus.name}');
    await fm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    _auth?.cancel();
    _auth = Supabase.instance.client.auth.onAuthStateChange.listen((s) {
      if (s.session != null) _save();
    });
    _refresh?.cancel();
    _refresh = fm.onTokenRefresh.listen((_) => _save());
    if (Supabase.instance.client.auth.currentSession != null) _save();

    // Tap on a notification while the app is in the background, or when it was closed
    _opened?.cancel();
    _opened = FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);
    final first = await fm.getInitialMessage();
    if (first != null) _handleTap(first);
  }

  static Future<void> _save() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      say(
        token == null ? 'token NULL' : 'got token ${token.substring(0, 8)}...',
      );
      if (token == null) return;
      await Supabase.instance.client.rpc(
        'register_device_token',
        params: {'p_token': token, 'p_platform': 'android'},
      );
      say('token SAVED');
    } catch (e) {
      say('save failed: $e');
      // Push is optional: never block the app because of it
    }
  }
}
