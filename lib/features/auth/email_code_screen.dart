import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';
import 'auth_scaffold.dart';

/// Passwordless sign-in: ask for a code by email, then enter it.
class EmailCodeScreen extends ConsumerStatefulWidget {
  const EmailCodeScreen({super.key});

  @override
  ConsumerState<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends ConsumerState<EmailCodeScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (validateEmail(_email.text) != null) {
      showMessage(context, 'Masukkan email yang benar');
      return;
    }
    final ok = await attempt(context,
        () => ref.read(apiProvider).requestEmailCode(_email.text.trim()));
    if (ok && mounted) setState(() => _sent = true);
  }

  Future<void> _verify() => attempt(
      context,
      () => ref
          .read(sessionProvider.notifier)
          .verifyEmailCode(_email.text.trim(), _code.text));

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      back: true,
      title: _sent ? 'Cek email kamu.' : 'Masuk tanpa kata sandi.',
      subtitle: _sent
          ? 'Masukkan 6 angka yang dikirim ke ${_email.text.trim()}.'
          : 'Lupa kata sandi? Kami kirim kode 6 angka ke email kamu untuk masuk.',
      children: _sent
          ? [
              TextField(
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: const InputDecoration(labelText: 'Kode'),
                onSubmitted: (_) => _verify(),
              ),
              const SizedBox(height: 20),
              BusyButton('Masuk', onPressed: _verify),
              TextButton(
                  onPressed: () => setState(() => _sent = false),
                  child: const Text('Ganti email atau kirim ulang')),
            ]
          : [
              TextField(
                controller: _email,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                onSubmitted: (_) => _send(),
              ),
              const SizedBox(height: 20),
              BusyButton('Kirim kode', onPressed: _send),
            ],
    );
  }
}
