import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'basket_store.dart';
import 'models.dart';
import 'shared_widgets.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late Future<BuyerProfile?> _future = Api.myProfile();

  void _reload() => setState(() {
    _future = Api.myProfile();
  });

  Future<void> _signOut() async {
    basket.clear();
    await supabase.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<BuyerProfile?>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorNote(
              message: friendlyError(snap.error!),
              onRetry: _reload,
            );
          }
          final p = snap.data;
          if (p == null) {
            return const EmptyNote(
              icon: Icons.person_off_outlined,
              title: 'No profile',
              body: 'Sign in again.',
            );
          }
          final rows = <MapEntry<String, String>>[
            MapEntry('Name', p.fullName ?? '-'),
            MapEntry('Shop', p.businessName ?? '-'),
            MapEntry('Phone', p.phone ?? '-'),
            MapEntry('City', p.city ?? '-'),
            MapEntry('Email', p.email ?? '-'),
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Text(
                'Account',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(color: lineColor(context)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: lineColor(context)),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Text(
                              rows[i].key,
                              style: TextStyle(color: mutedColor(context)),
                            ),
                            const Spacer(),
                            Flexible(
                              child: Text(
                                rows[i].value,
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sellers see your name, shop, phone and city when you send them a request.',
                style: TextStyle(color: mutedColor(context), fontSize: 13),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final saved = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => _EditProfileScreen(profile: p),
                      ),
                    );
                    if (saved == true) _reload();
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit details'),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.translate_rounded),
                title: const Text('Language'),
                trailing: const LangButton(),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: TextButton.icon(
                  onPressed: _signOut,
                  icon: Icon(Icons.logout, color: badColor(context)),
                  label: Text(
                    'Sign out',
                    style: TextStyle(color: badColor(context)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EditProfileScreen extends StatefulWidget {
  final BuyerProfile profile;
  const _EditProfileScreen({required this.profile});

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  late final _name = TextEditingController(text: widget.profile.fullName ?? '');
  late final _shop = TextEditingController(
    text: widget.profile.businessName ?? '',
  );
  late final _phone = TextEditingController(text: widget.profile.phone ?? '');
  late final _city = TextEditingController(text: widget.profile.city ?? '');
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    for (final c in [_name, _shop, _phone, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final phone = _phone.text.replaceAll(RegExp(r'[^0-9+]'), '');
    if (_name.text.trim().isEmpty ||
        _shop.text.trim().isEmpty ||
        _city.text.trim().isEmpty) {
      return setState(() => _error = 'Fill in your name, shop name and city.');
    }
    if (phone.length < 10) {
      return setState(() => _error = 'Enter a valid phone number.');
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await Api.updateProfile(
        fullName: _name.text.trim(),
        businessName: _shop.text.trim(),
        phone: phone,
        city: _city.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Edit details',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: _dec('Your name'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _shop,
            textCapitalization: TextCapitalization.words,
            decoration: _dec('Shop name'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: _dec('Phone number'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _city,
            textCapitalization: TextCapitalization.words,
            decoration: _dec('City'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_error, style: TextStyle(color: badColor(context))),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'Saving...' : 'Save'),
            ),
          ),
        ],
      ),
    );
  }
}
