import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api_service.dart';
import 'auth_screens.dart';
import 'home_shell.dart';
import 'models.dart';
import 'shared_widgets.dart';

// Decides what to show: sign-in, or the app. Only retailer (buyer) accounts may use this app.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = supabase.auth.currentSession;
        if (session == null) return const LoginScreen();
        return _ProfileCheck(key: ValueKey(session.user.id));
      },
    );
  }
}

class _ProfileCheck extends StatefulWidget {
  const _ProfileCheck({super.key});

  @override
  State<_ProfileCheck> createState() => _ProfileCheckState();
}

class _ProfileCheckState extends State<_ProfileCheck> {
  late Future<BuyerProfile?> _future = Api.myProfile();

  void _retry() => setState(() {
    _future = Api.myProfile();
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BuyerProfile?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return Scaffold(
            body: ErrorNote(
              message: friendlyError(snap.error!),
              onRetry: _retry,
            ),
          );
        }
        final p = snap.data;
        if (p == null) {
          return _Blocked(
            title: 'Account not found',
            body: 'We could not find your account. Please sign in again.',
          );
        }
        if (p.role != 'buyer') {
          return _Blocked(
            title: 'This app is for retailers',
            body:
                'Sellers manage their stock on the website. Please sign in with a retailer account here.',
          );
        }
        if (p.status != 'active') {
          return _Blocked(
            title: 'Account not active',
            body:
                'Your account is not active right now. Please contact support.',
          );
        }
        return const HomeShell();
      },
    );
  }
}

class _Blocked extends StatelessWidget {
  final String title;
  final String body;
  const _Blocked({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            EmptyNote(icon: Icons.lock_outline, title: title, body: body),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => supabase.auth.signOut(),
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }
}
