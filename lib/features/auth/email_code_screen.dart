import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';
import 'auth_scaffold.dart';

/// Forgotten password: ask for a code by email, then choose a new password with it.
/// The code also signs in on its own.
class EmailCodeScreen extends ConsumerStatefulWidget {
  /// Already typed on the login screen.
  final String email;

  const EmailCodeScreen({super.key, this.email = ''});

  @override
  ConsumerState<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends ConsumerState<EmailCodeScreen> {
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<bool> _send() async {
    if (validateEmail(_email.text) != null) {
      showMessage(context, 'Masukkan email yang benar');
      return false;
    }
    final ok = await attempt(context,
        () => ref.read(apiProvider).requestEmailCode(_email.text.trim()));
    if (ok && mounted) setState(() => _sent = true);
    return ok;
  }

  Future<void> _resend() async {
    _code.clear();
    if (await _send() && mounted) showMessage(context, 'Kode baru dikirim');
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    await attempt(
        context,
        () => ref
            .read(sessionProvider.notifier)
            .resetPassword(_email.text.trim(), _code.text, _password.text));
  }

  Future<void> _signIn() async {
    if (_code.text.length != 6) {
      showMessage(context, 'Masukkan 6 angka dari email');
      return;
    }
    await attempt(
        context,
        () => ref
            .read(sessionProvider.notifier)
            .verifyEmailCode(_email.text.trim(), _code.text));
  }

  @override
  Widget build(BuildContext context) {
    // Back from the code returns to the address, to correct it.
    return PopScope(
      canPop: !_sent,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _sent = false);
      },
      child: AuthScaffold(
        back: true,
        title: _sent ? 'Buat kata sandi baru.' : 'Lupa kata sandi?',
        subtitle: _sent
            ? 'Masukkan 6 angka yang kami kirim ke ${_email.text.trim()}.'
            : 'Kami kirim kode 6 angka ke email kamu.',
        children: _sent
            ? [
                Form(
                  key: _form,
                  child: AutofillGroup(
                    child: Column(
                      children: [
                        CodeField(_code,
                            validator: (v) => v?.length == 6
                                ? null
                                : 'Masukkan 6 angka dari email'),
                        const SizedBox(height: 12),
                        PasswordField(_password,
                            label: 'Kata sandi baru',
                            isNew: true,
                            validator: (v) => (v?.length ?? 0) >= 8
                                ? null
                                : 'Pakai minimal 8 karakter',
                            onSubmitted: _reset),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                BusyButton('Simpan dan masuk', onPressed: _reset),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    TextButton(
                        onPressed: _resend,
                        child: const Text('Kirim ulang kode')),
                    TextButton(
                        onPressed: _signIn,
                        child: const Text('Masuk tanpa mengganti')),
                  ],
                ),
              ]
            : [
                TextField(
                  controller: _email,
                  autofocus: true,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email'),
                  onSubmitted: (_) => _send(),
                ),
                const SizedBox(height: 16),
                BusyButton('Kirim kode', onPressed: _send),
              ],
      ),
    );
  }
}
