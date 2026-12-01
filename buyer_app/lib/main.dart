import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'auth_gate.dart';
import 'push_service.dart';
import 'i18n.dart';

/// Starts the app FIRST (so the screen is never blank), then does slow work in the background.
/// If something fails at startup, the reason is shown on screen instead of a white page.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Show the error text on screen (also in release) instead of a blank/grey page.
  ErrorWidget.builder = (details) => Material(
    color: const Color(0xFFFFFFFF),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Text(
          'Error: ${details.exceptionAsString()}',
          style: const TextStyle(color: Color(0xFFB00020), fontSize: 13),
        ),
      ),
    ),
  );

  String? startupError;
  try {
    await loadLang().timeout(const Duration(seconds: 5));
  } catch (e) {
    debugPrint('loadLang failed: $e');
  }
  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    ).timeout(const Duration(seconds: 15));
  } catch (e) {
    startupError = 'Could not start: $e';
  }

  runZonedGuarded(() {
    runApp(
      startupError == null
          ? const RetailerApp()
          : _StartupError(message: startupError),
    );
  }, (e, s) => debugPrint('Uncaught: $e'));

  // Push notifications start in the background and can never block or crash the app.
  if (startupError == null) {
    unawaited(_startPush());
  }
}

Future<void> _startPush() async {
  try {
    await Firebase.initializeApp().timeout(const Duration(seconds: 10));
    await PushService.start().timeout(const Duration(seconds: 20));
  } catch (e) {
    debugPrint('PUSH init failed: $e');
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'JewelDhan could not connect',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Check your internet connection and the phone date/time, then reopen the app.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF777777),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RetailerApp extends StatelessWidget {
  const RetailerApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Changing the language rebuilds the whole app so every screen picks it up.
    return ValueListenableBuilder<String>(
      valueListenable: appLang,
      builder: (context, lang, _) =>
          KeyedSubtree(key: ValueKey(lang), child: _buildApp()),
    );
  }

  Widget _buildApp() {
    return MaterialApp(
      title: 'JewelDhan',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );
  }
}
