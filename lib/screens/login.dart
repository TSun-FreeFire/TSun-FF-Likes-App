import 'package:flutter/material.dart';
import '../api.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoggedIn;
  const LoginScreen({super.key, required this.onLoggedIn});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _url = TextEditingController(text: ApiClient.instance.baseUrl);
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  Future<void> _submit() async {
    if (_user.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => _error = 'Enter username and password.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await ApiClient.instance.setBaseUrl(_url.text);
      await ApiClient.instance.login(_user.text.trim(), _pass.text);
      widget.onLoggedIn();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF6D9DC), Color(0xFFDCEBFF), Color(0xFFFFFBFC)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.favorite, size: 44, color: Color(0xFFD6336C)),
                    const SizedBox(height: 8),
                    const Text('TSun Controller',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                    const Text('Owner sign-in'),
                    const SizedBox(height: 20),
                    TextField(controller: _user,
                        decoration: const InputDecoration(
                            labelText: 'Username', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: _pass, obscureText: _obscure,
                        decoration: InputDecoration(
                            labelText: 'Password',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            )),
                        onSubmitted: (_) => _submit()),
                    const SizedBox(height: 12),
                    TextField(controller: _url,
                        decoration: const InputDecoration(
                            labelText: 'Server URL', border: OutlineInputBorder())),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(width: double.infinity,
                      child: FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(height: 20, width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Log in'),
                      )),
                    const SizedBox(height: 8),
                    const Text(
                      'Your password is never stored. Only the session cookie is kept, in Android Keystore-backed secure storage.',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 11)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
