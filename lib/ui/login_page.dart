// lib/ui/login_page.dart
import 'package:flutter/material.dart';
import '../cloud/auth_service.dart';
import 'app_theme.dart';

/// Саҳифаи воридшавӣ ва бақайдгирӣ (ном ва парол).
/// Пас аз воридшавии бомуваффақият main.dart худкор ба Dashboard мегузарад.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  final _fullName = TextEditingController();
  final _school = TextEditingController();

  bool _register = false;
  bool _busy = false;
  bool _hidden = true;
  String? _error;

  @override
  void dispose() {
    for (final c in [_username, _password, _repeat, _fullName, _school]) {
      c.dispose();
    }
    super.dispose();
  }

  void _switchMode(bool register) {
    setState(() {
      _register = register;
      _error = null;
    });
    _form.currentState?.reset();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_register) {
        await AuthService.signUp(
          username: _username.text,
          password: _password.text,
          fullName: _fullName.text,
          school: _school.text,
        );
      } else {
        await AuthService.signIn(_username.text, _password.text);
      }
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required(String? value, String label) =>
      (value ?? '').trim().isEmpty ? '$label-ро ворид кунед' : null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Form(
                    key: _form,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _header(scheme),
                          const SizedBox(height: 20),
                          _modeSwitch(),
                          const SizedBox(height: 20),
                          ..._fields(),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            _errorBox(context),
                          ],
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _register ? 'Бақайдгирӣ' : 'Ворид шудан',
                                  ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _switchMode(!_register),
                            child: Text(
                              _register
                                  ? 'Ҳисоб доред? Ворид шавед'
                                  : 'Ҳисоб надоред? Бақайдгирӣ кунед',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ColorScheme scheme) => Column(
    children: [
      Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: Tones.blue.bg(context),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.school, size: 34, color: Tones.blue.fg(context)),
      ),
      const SizedBox(height: 12),
      const Text(
        'Роҳнамои омӯзгор',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 4),
      Text(
        'Фазои кории омӯзгор',
        style: TextStyle(color: scheme.onSurfaceVariant),
      ),
    ],
  );

  Widget _modeSwitch() => SegmentedButton<bool>(
    segments: const [
      ButtonSegment(
        value: false,
        label: Text('Воридшавӣ'),
        icon: Icon(Icons.login),
      ),
      ButtonSegment(
        value: true,
        label: Text('Бақайдгирӣ'),
        icon: Icon(Icons.person_add),
      ),
    ],
    selected: {_register},
    onSelectionChanged: _busy ? null : (s) => _switchMode(s.first),
  );

  List<Widget> _fields() => [
    if (_register) ...[
      TextFormField(
        controller: _fullName,
        enabled: !_busy,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
        decoration: const InputDecoration(
          labelText: 'Ному насаб',
          prefixIcon: Icon(Icons.badge_outlined),
        ),
        validator: (v) => _required(v, 'Ному насаб'),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _school,
        enabled: !_busy,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: 'Мактаб (масалан: МТМУ №5, ш. Душанбе)',
          prefixIcon: Icon(Icons.apartment_outlined),
        ),
        validator: (v) => _required(v, 'Номи мактаб'),
      ),
      const SizedBox(height: 12),
    ],
    TextFormField(
      controller: _username,
      enabled: !_busy,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.username],
      decoration: const InputDecoration(
        labelText: 'Номи корбар',
        helperText: 'Ҳарфҳои лотинӣ, рақам, _ ва . (масалан: karim_01)',
        prefixIcon: Icon(Icons.person_outline),
      ),
      validator: checkUsername,
    ),
    const SizedBox(height: 12),
    TextFormField(
      controller: _password,
      enabled: !_busy,
      obscureText: _hidden,
      textInputAction: _register ? TextInputAction.next : TextInputAction.done,
      autofillHints: [
        _register ? AutofillHints.newPassword : AutofillHints.password,
      ],
      onFieldSubmitted: (_) => _register ? null : _submit(),
      decoration: InputDecoration(
        labelText: 'Парол',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _hidden ? 'Нишон додан' : 'Пинҳон кардан',
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
      validator: checkPassword,
    ),
    if (_register) ...[
      const SizedBox(height: 12),
      TextFormField(
        controller: _repeat,
        enabled: !_busy,
        obscureText: _hidden,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _submit(),
        decoration: const InputDecoration(
          labelText: 'Такрори парол',
          prefixIcon: Icon(Icons.lock_reset),
        ),
        validator: (v) =>
            v != _password.text ? 'Паролҳо мувофиқ нестанд' : null,
      ),
    ],
  ];

  Widget _errorBox(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Tones.red.bg(context),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Icon(Icons.error_outline, color: Tones.red.fg(context)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(_error!, style: TextStyle(color: Tones.red.fg(context))),
        ),
      ],
    ),
  );
}
