import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:supabase_flutter/supabase_flutter.dart' show OtpType;
import 'i18n.dart';
import 'api_service.dart';
import 'app_theme.dart';

InputDecoration _decoration(
  BuildContext context,
  String label, {
  String? hint,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Theme.of(context).colorScheme.surface,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: lineColor(context)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: lineColor(context)),
    ),
  );
}

class _AuthFrame extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  const _AuthFrame({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: const [LangButton(), SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/logo-mark.png',
                        width: 56,
                        height: 56,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'JEWELDHAN',
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 26,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 4,
                          color: const Color(0xFFD8AA48),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(color: mutedColor(context), height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  String _error = '';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await supabase.auth.signInWithPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
      // The app moves on by itself: AuthGate listens for the new session
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthFrame(
      title: 'Welcome back',
      subtitle: 'Sign in to browse wholesale stock and send requests.',
      children: [
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: _decoration(context, 'Email'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _password,
          obscureText: _hide,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _signIn(),
          decoration: _decoration(context, 'Password').copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                _hide
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () => setState(() => _hide = !_hide),
            ),
          ),
        ),
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_error, style: TextStyle(color: badColor(context))),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            onPressed: _busy ? null : _signIn,
            child: Text(_busy ? 'Signing in...' : 'Sign in'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: _busy
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
            child: const Text('Create a free account'),
          ),
        ),
      ],
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _shop = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;
  bool _codeStep =
      false; // after sign-up: enter the 6-digit code from the email
  String _error = '';
  String _info = '';
  int _wait = 0; // seconds before a new code can be requested
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_name, _shop, _phone, _city, _email, _password, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  void _startWait() {
    _timer?.cancel();
    setState(() => _wait = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait = _wait - 1);
      if (_wait <= 0) t.cancel();
    });
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (!RegExp(r'^\d{6,10}$').hasMatch(code)) {
      return setState(() => _error = 'Enter the code from the email.');
    }
    setState(() {
      _busy = true;
      _error = '';
      _info = '';
    });
    try {
      await supabase.auth.verifyOTP(
        email: _email.text.trim(),
        token: code,
        type: OtpType.signup,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error =
              'That code is not correct or has expired. Check it, or ask for a new code.';
        });
      }
      return;
    }
    // Verified. Send them to the sign-in page.
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await supabase.auth.signOut();
    } catch (_) {}
    nav.popUntil((r) => r.isFirst);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Email verified. Sign in to continue.'),
        ),
      );
  }

  Future<void> _resend() async {
    if (_wait > 0) return;
    setState(() {
      _error = '';
      _info = '';
    });
    try {
      await supabase.auth.resend(
        type: OtpType.signup,
        email: _email.text.trim(),
      );
      if (!mounted) return;
      setState(() => _info = 'We sent a new code.');
      _startWait();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
  }

  Future<void> _register() async {
    final phone = _phone.text.replaceAll(RegExp(r'[^0-9+]'), '');
    if (_name.text.trim().isEmpty ||
        _shop.text.trim().isEmpty ||
        _city.text.trim().isEmpty) {
      return setState(() => _error = 'Fill in your name, shop name and city.');
    }
    if (phone.length < 10)
      return setState(() => _error = 'Enter a valid phone number.');
    if (!_email.text.contains('@'))
      return setState(() => _error = 'Enter a valid email.');
    if (_password.text.length < 6)
      return setState(() => _error = 'Password must be at least 6 characters.');

    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final res = await supabase.auth.signUp(
        email: _email.text.trim(),
        password: _password.text,
        // The database creates the retailer profile from this
        data: {
          'role': 'buyer',
          'full_name': _name.text.trim(),
          'business_name': _shop.text.trim(),
          'phone': phone,
          'city': _city.text.trim(),
        },
      );
      if (!mounted) return;
      // An email that is already registered comes back without an error but with no identities
      if (res.user != null && (res.user!.identities ?? []).isEmpty) {
        setState(
          () => _error = 'This email is already registered. Sign in instead.',
        );
        return;
      }
      if (res.session == null) {
        // Email confirmation is on: show the code box right here
        setState(() => _codeStep = true);
        _startWait();
      } else {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_codeStep) {
      return _AuthFrame(
        title: 'Enter the code',
        subtitle:
            'We emailed a 6-digit code to ${_email.text.trim()}. Type it here to verify your email.',
        children: [
          TextField(
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 10,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
            ),
            onSubmitted: (_) => _verify(),
            decoration: _decoration(
              context,
              'Code from the email',
            ).copyWith(counterText: ''),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_error, style: TextStyle(color: badColor(context))),
          ],
          if (_info.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_info, style: TextStyle(color: okColor(context))),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _busy ? null : _verify,
              child: Text(_busy ? 'Checking...' : 'Verify code'),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Nothing in your inbox after a few minutes? Check your spam folder.',
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedColor(context), fontSize: 13),
          ),
          const SizedBox(height: 8),
          Center(
            child: _wait > 0
                ? Text(
                    'You can ask for a new code in ${_wait}s.',
                    style: TextStyle(color: mutedColor(context), fontSize: 13),
                  )
                : TextButton(
                    onPressed: _resend,
                    child: const Text('Send a new code'),
                  ),
          ),
          Center(
            child: TextButton(
              onPressed: () => setState(() {
                _codeStep = false;
                _code.clear();
                _error = '';
                _info = '';
              }),
              child: const Text('Use a different email'),
            ),
          ),
        ],
      );
    }
    return _AuthFrame(
      title: 'Create your account',
      subtitle:
          'Free for retailers. Sellers see these details only when you send them a request.',
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: _decoration(context, 'Your name'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _shop,
          textCapitalization: TextCapitalization.words,
          decoration: _decoration(context, 'Shop name'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: _decoration(context, 'Phone number'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _city,
          textCapitalization: TextCapitalization.words,
          decoration: _decoration(context, 'City'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: _decoration(context, 'Email'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: _decoration(
            context,
            'Password',
            hint: 'At least 6 characters',
          ),
        ),
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_error, style: TextStyle(color: badColor(context))),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            onPressed: _busy ? null : _register,
            child: Text(_busy ? 'Creating account...' : 'Create account'),
          ),
        ),
      ],
    );
  }
}
