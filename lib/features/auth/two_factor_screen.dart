import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';
import 'auth_scaffold.dart';

class TwoFactorScreen extends ConsumerStatefulWidget {
  const TwoFactorScreen({super.key});

  @override
  ConsumerState<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends ConsumerState<TwoFactorScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() => attempt(context,
      () => ref.read(sessionProvider.notifier).verifySecondFactor(_code.text));

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Verifikasi dua langkah',
      subtitle:
          'Masukkan kode dari aplikasi authenticator, atau salah satu kode pemulihan.',
      children: [
        TextField(
          controller: _code,
          autofocus: true,
          autocorrect: false,
          autofillHints: const [AutofillHints.oneTimeCode],
          decoration: const InputDecoration(labelText: 'Kode'),
          onSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: 20),
        BusyButton('Verifikasi', onPressed: _verify),
        TextButton(
          onPressed: ref.read(sessionProvider.notifier).cancelSecondFactor,
          child: const Text('Kembali ke halaman masuk'),
        ),
      ],
    );
  }
}
