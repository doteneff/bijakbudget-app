import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';
import 'auth_scaffold.dart';

/// Comes before home for an account that so far only signs in with Google, Yahoo or
/// an emailed code, so it keeps working if those are ever dropped.
class CreatePasswordScreen extends ConsumerStatefulWidget {
  const CreatePasswordScreen({super.key});

  @override
  ConsumerState<CreatePasswordScreen> createState() =>
      _CreatePasswordScreenState();
}

class _CreatePasswordScreenState extends ConsumerState<CreatePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await attempt(context, () async {
      final res = await ref.read(apiProvider).setPassword('', _password.text);
      // The old token stops working, and the new session opens home.
      await ref.read(sessionProvider.notifier).replaceSession(res);
    });
    if (ok && mounted) showMessage(context, 'Kata sandi disimpan');
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.read(sessionProvider).user?.email;
    return AuthScaffold(
      title: 'Buat kata sandi dulu.',
      subtitle:
          'Lain kali kamu bisa masuk cukup dengan email dan kata sandi ini. Tombol Google dan Yahoo tetap bisa dipakai.',
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              children: [
                TextFormField(
                  initialValue: email,
                  enabled: false,
                  autofillHints: const [AutofillHints.username],
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                NewPasswordFields(_password, _repeat, onSubmitted: _save),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        BusyButton('Simpan dan lanjutkan', onPressed: _save),
        TextButton(
          onPressed: ref.read(sessionProvider.notifier).signOut,
          child: const Text('Keluar dari akun'),
        ),
      ],
    );
  }
}
