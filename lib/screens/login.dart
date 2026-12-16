import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoggedIn;
  const LoginScreen({super.key, required this.onLoggedIn});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  late final AnimationController _rise =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650))
        ..forward();

  @override
  void dispose() { _rise.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if (_user.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => _error = 'Enter username and password.');
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() { _busy = true; _error = null; });
    try {
      // No server field on this screen by design: the app talks to the
      // saved server (changeable later in More → Settings).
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
    final t = context.tokens;
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: AnimatedBuilder(
                  animation: _rise,
                  builder: (_, child) {
                    final v = Curves.easeOutCubic.transform(_rise.value);
                    return Opacity(opacity: v,
                        child: Transform.translate(
                            offset: Offset(0, 26 * (1 - v)), child: child));
                  },
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    // ---- hero mark ----
                    Container(
                      width: 92, height: 92,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(kRadiusHero),
                        boxShadow: t.cardShadow,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(kRadiusHero),
                        child: Image.asset('assets/logo.png',
                            width: 92, height: 92, fit: BoxFit.cover,
                            semanticLabel: 'TSun Controller logo',
                            errorBuilder: (_, __, ___) => Container(
                              color: context.scheme.primary,
                              child: const Icon(Icons.favorite_rounded,
                                  color: Colors.white, size: 44),
                            )),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text('TSun Controller', style: context.tt.displaySmall,
                        textAlign: TextAlign.center),
                    const SizedBox(height: 6),
                    Text('Your Free Fire likes console,\nin your pocket.',
                        style: context.tt.bodySmall, textAlign: TextAlign.center),
                    const SizedBox(height: 28),
                    // ---- floating glass card ----
                    GlassCard(
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Align(alignment: Alignment.centerLeft,
                          child: Text('Owner sign-in', style: context.tt.titleLarge)),
                        const SizedBox(height: 4),
                        Align(alignment: Alignment.centerLeft,
                          child: Text('Private console — owners only.',
                              style: context.tt.bodySmall)),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _user,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.username],
                          decoration: const InputDecoration(
                            labelText: 'Username',
                            prefixIcon: Icon(Icons.person_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _pass,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_rounded),
                            suffixIcon: IconButton(
                              tooltip: _obscure ? 'Show password' : 'Hide password',
                              icon: Icon(_obscure
                                  ? Icons.visibility_rounded
                                  : Icons.visibility_off_rounded),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5484D).withOpacity(0.10),
                              borderRadius: BorderRadius.circular(kRadiusSm),
                              border: Border.all(
                                  color: const Color(0xFFE5484D).withOpacity(0.45)),
                            ),
                            child: Row(children: [
                              const Icon(Icons.error_rounded,
                                  color: Color(0xFFE5484D), size: 18),
                              const SizedBox(width: 9),
                              Expanded(child: Text(_error!,
                                  style: const TextStyle(
                                      color: Color(0xFFC62F35),
                                      fontWeight: FontWeight.w600, fontSize: 13))),
                            ]),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_error == null) const SizedBox(height: 20),
                        PrimaryButton(
                          label: 'Log in',
                          icon: Icons.arrow_forward_rounded,
                          busy: _busy,
                          onPressed: _busy ? null : _submit,
                        ),
                      ]),
                    ),
                    const SizedBox(height: 18),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.shield_rounded, size: 14, color: t.faintText),
                      const SizedBox(width: 6),
                      Flexible(child: Text(
                        'Password is never stored — only the session cookie, in Keystore-backed secure storage.',
                        style: context.tt.labelSmall, textAlign: TextAlign.center)),
                    ]),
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
