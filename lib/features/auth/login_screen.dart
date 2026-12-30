import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/session_provider.dart';
import '../../core/services/browser_tab.dart'
    if (dart.library.js_interop) '../../core/services/browser_tab_web.dart';
import '../../core/widgets/ui.dart';
import 'auth_scaffold.dart';

/// iPhones never offer to install a web app, so the sign-in screen explains how.
final installHintProvider = Provider<bool>((ref) =>
    kIsWeb && defaultTargetPlatform == TargetPlatform.iOS && inBrowserTab);

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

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
    return AuthScaffold(
      showcase: true,
      title: 'Bijak atur budget,\ntenang tiap bulan.',
      subtitle:
          'Catat pengeluaran dan lihat sisanya,\nsendiri atau sekeluarga.',
      children: [
        if (ref.watch(installHintProvider)) ...[
          const _InstallHint(),
          const SizedBox(height: 18),
        ],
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
                PasswordField(_password,
                    validator: (v) =>
                        (v?.isEmpty ?? true) ? 'Masukkan kata sandi' : null,
                    onSubmitted: _login),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () =>
                context.push('/email-code', extra: _email.text.trim()),
            child: const Text('Lupa kata sandi?'),
          ),
        ),
        const SizedBox(height: 4),
        BusyButton('Masuk', onPressed: _login),
        const SocialButtons(),
        const SizedBox(height: 8),
        AuthSwitch('Belum punya akun?', 'Daftar',
            onPressed: () => context.push('/register')),
      ],
    );
  }
}

class _InstallHint extends StatelessWidget {
  const _InstallHint();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: c.secondaryContainer, borderRadius: BorderRadius.circular(18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(PhosphorIconsRegular.export,
              size: 20, color: c.onSecondaryContainer),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pasang dulu di iPhone',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text(
                    'Di Safari, ketuk Bagikan lalu Tambah ke Layar Utama. Setelah itu masuk lewat ikon BijakBudget.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
