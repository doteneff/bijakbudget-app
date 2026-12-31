import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';
import 'auth_scaffold.dart';

/// The account details, then the emailed code that proves the address and creates the account.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  final _code = TextEditingController();
  bool _confirming = false;

  /// The address that has a code, so going back to fix a name does not ask for another.
  String? _sentTo;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _repeat.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<bool> _send() async {
    final email = _email.text.trim();
    final ok = await attempt(
        context, () => ref.read(apiProvider).requestRegisterCode(email));
    if (ok && mounted) {
      _code.clear();
      _sentTo = email;
    }
    return ok;
  }

  Future<void> _continue() async {
    if (!_form.currentState!.validate()) return;
    if (_sentTo != _email.text.trim() && !await _send()) return;
    if (mounted) setState(() => _confirming = true);
  }

  Future<void> _resend() async {
    if (await _send() && mounted) showMessage(context, 'Kode baru dikirim');
  }

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;
    await attempt(
        context,
        () => ref
            .read(sessionProvider.notifier)
            .register(_name.text.trim(), _sentTo!, _password.text, _code.text));
  }

  @override
  Widget build(BuildContext context) {
    // Back from the code returns to the details, to correct them.
    return PopScope(
      canPop: !_confirming,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _confirming = false);
      },
      child: _confirming ? _codeStep() : _detailsStep(),
    );
  }

  Widget _codeStep() {
    return AuthScaffold(
      key: const ValueKey('code'),
      back: true,
      title: 'Cek email kamu.',
      subtitle:
          'Masukkan 6 angka yang kami kirim ke $_sentTo. Belum ada? Lihat juga folder spam.',
      children: [
        Form(
          key: _form,
          child: CodeField(_code,
              validator: (v) =>
                  v?.length == 6 ? null : 'Masukkan 6 angka dari email'),
        ),
        const SizedBox(height: 16),
        BusyButton('Buat akun', onPressed: _register),
        TextButton(onPressed: _resend, child: const Text('Kirim ulang kode')),
      ],
    );
  }

  Widget _detailsStep() {
    return AuthScaffold(
      key: const ValueKey('details'),
      back: true,
      title: 'Mulai bijak hari ini.',
      subtitle:
          'Buat akun, lalu ajak keluarga kapan saja. Buku pribadi kamu tetap hanya terlihat oleh kamu.',
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Nama'),
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Masukkan nama' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'Email'),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  validator: validateEmail,
                ),
                const SizedBox(height: 12),
                NewPasswordFields(_password, _repeat, onSubmitted: _continue),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        BusyButton('Daftar', onPressed: _continue),
        const SocialButtons(),
        const SizedBox(height: 12),
        AuthSwitch('Sudah punya akun?', 'Masuk',
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/login')),
      ],
    );
  }
}
