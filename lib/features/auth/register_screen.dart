import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import 'auth_scaffold.dart';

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

  bool get _longEnough => _password.text.length >= 8;
  bool get _same => _repeat.text.isNotEmpty && _repeat.text == _password.text;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;
    await attempt(
        context,
        () => ref
            .read(sessionProvider.notifier)
            .register(_name.text.trim(), _email.text.trim(), _password.text));
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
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
                PasswordField(_password,
                    isNew: true,
                    validator: (_) =>
                        _longEnough ? null : 'Pakai minimal 8 karakter'),
                const SizedBox(height: 12),
                PasswordField(_repeat,
                    label: 'Ulangi kata sandi',
                    isNew: true,
                    validator: (_) => _same ? null : 'Kata sandinya belum sama',
                    onSubmitted: _register),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ListenableBuilder(
          listenable: Listenable.merge([_password, _repeat]),
          builder: (context, _) => Wrap(
            spacing: 18,
            runSpacing: 6,
            children: [
              _Check('Minimal 8 karakter', _longEnough),
              _Check('Keduanya sama', _same),
            ],
          ),
        ),
        const SizedBox(height: 20),
        BusyButton('Daftar', onPressed: _register),
        const SocialButtons(),
        const SizedBox(height: 12),
        AuthSwitch('Sudah punya akun?', 'Masuk',
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/login')),
      ],
    );
  }
}

/// A password rule that ticks itself while typing.
class _Check extends StatelessWidget {
  final String label;
  final bool met;

  const _Check(this.label, this.met);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = met ? colors.income : colors.onSurfaceVariant;
    return Semantics(
      checked: met,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: motion(context, 240),
            child: Icon(
                met
                    ? PhosphorIconsFill.checkCircle
                    : PhosphorIconsRegular.circle,
                key: ValueKey(met),
                size: 18,
                color: color),
          ),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}
