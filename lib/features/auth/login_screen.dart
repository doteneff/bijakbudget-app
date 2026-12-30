import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';
import 'auth_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    await attempt(
        context,
        () => ref
            .read(sessionProvider.notifier)
            .login(_email.text.trim(), _password.text));
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.read(sessionProvider.notifier);
    return AuthScaffold(
      title: 'BijakBudget',
      subtitle: 'Masuk untuk mencatat pengeluaran.',
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              children: [
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'Email'),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  validator: validateEmail,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  decoration: InputDecoration(
                    labelText: 'Kata sandi',
                    suffixIcon: IconButton(
                      tooltip: _obscure
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      icon: Icon(_obscure
                          ? PhosphorIconsRegular.eye
                          : PhosphorIconsRegular.eyeSlash),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  validator: (v) =>
                      (v?.isEmpty ?? true) ? 'Masukkan kata sandi' : null,
                  onFieldSubmitted: (_) => _login(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        BusyButton('Masuk', onPressed: _login),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => context.push('/email-code'),
          child: const Text('Masuk dengan kode email'),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            Expanded(child: Divider()),
            Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('atau')),
            Expanded(child: Divider()),
          ]),
        ),
        BusyButton('Lanjutkan dengan Google',
            outlined: true,
            onPressed: () => attempt(context, session.loginWithGoogle)),
        const SizedBox(height: 10),
        BusyButton('Lanjutkan dengan Yahoo',
            outlined: true,
            onPressed: () => attempt(context, session.loginWithYahoo)),
        const SizedBox(height: 20),
        TextButton(
          onPressed: () => context.push('/register'),
          child: const Text('Belum punya akun? Daftar'),
        ),
      ],
    );
  }
}
