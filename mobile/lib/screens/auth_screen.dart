import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/shop_provider.dart';
import '../repositories/demo_data.dart';
import '../widgets/shop_widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.register = false});

  final bool register;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _code = TextEditingController();
  late bool _register = widget.register;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final shop = context.read<ShopProvider>();
    final complete = _register
        ? await shop.register(_name.text, _email.text)
        : await shop.signIn(_code.text);
    if (!mounted) return;
    if (complete) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = shop.actionError);
    }
  }

  void _switchMode() {
    _form.currentState?.reset();
    setState(() {
      _register = !_register;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return ShopScaffold(
      title: _register ? 'Registracija' : 'Prijava',
      body: ShopList(
        children: [
          SectionHeading(_register ? 'Novi nalog' : 'Izaberi nalog'),
          const SizedBox(height: 8),
          Text(
            _register
                ? 'Unesi nadimak i izmišljenu adresu na domenu example.test.'
                : 'Izaberi javni nalog kupca ili administratora. Za prijavu na nalog kreiran u ovoj sesiji unesi imejl adresu.',
          ),
          const SizedBox(height: 20),
          if (!_register) ...[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.person_outline_rounded),
                  label: const Text('Kupac'),
                  onPressed: shop.busy
                      ? null
                      : () => _code.text = demoBuyerCode,
                ),
                ActionChip(
                  avatar: const Icon(Icons.admin_panel_settings_outlined),
                  label: const Text('Administrator'),
                  onPressed: shop.busy
                      ? null
                      : () => _code.text = demoAdminCode,
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_register) ...[
                  ShopField(
                    label: 'Prikazno ime',
                    controller: _name,
                    maxLength: 40,
                    validator: (value) => (value ?? '').trim().length < 2
                        ? 'Unesi bar dva znaka.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  ShopField(
                    label: 'Imejl adresa',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    helperText: 'Na primer, igrac@example.test',
                    validator: (value) =>
                        RegExp(
                          r'^[a-zA-Z0-9._-]+@example\.test$',
                          caseSensitive: false,
                        ).hasMatch((value ?? '').trim())
                        ? null
                        : 'Koristi adresu na domenu example.test.',
                  ),
                ] else
                  ShopField(
                    label: 'Oznaka naloga ili imejl adresa',
                    controller: _code,
                    textInputAction: TextInputAction.done,
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Izaberi nalog ili unesi adresu.'
                        : null,
                  ),
                if (_error case final String error) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: shop.busy ? null : _submit,
                  child: Text(_register ? 'Kreiraj nalog' : 'Prijavi se'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: shop.busy ? null : _switchMode,
                  child: Text(
                    _register ? 'Već imaš nalog? Prijavi se' : 'Kreiraj nalog',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
